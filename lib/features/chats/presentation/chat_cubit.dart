import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/api_failure.dart';
import '../data/ai_credit_usage.dart';
import '../data/chat_models.dart';
import '../data/chats_repository.dart';

class ChatState {
  const ChatState({
    this.chatId,
    this.messages = const [],
    this.loading = false,
    this.sending = false,
    this.deciding = false,
    this.error,
    this.failedMessageId,
    this.remainingCredits,
    this.checkingCredits = false,
    this.creditUsage,
    this.creditsUnavailable = false,
    this.unsentMessageIds = const {},
    this.sendingMessageId,
  });
  final String? chatId, error, failedMessageId, sendingMessageId;
  final int? remainingCredits;
  final bool checkingCredits, creditsUnavailable;
  final AiCreditUsage? creditUsage;
  bool get canChat =>
      !creditsUnavailable && remainingCredits != null && remainingCredits! > 0;
  final List<ChatMessage> messages;
  final Set<String> unsentMessageIds;
  final bool loading, sending, deciding;
  ChatState copyWith({
    String? chatId,
    List<ChatMessage>? messages,
    Set<String>? unsentMessageIds,
    String? sendingMessageId,
    bool? loading,
    bool? sending,
    bool? deciding,
    String? error,
    String? failedMessageId,
    int? remainingCredits,
    bool? checkingCredits,
    AiCreditUsage? creditUsage,
    bool? creditsUnavailable,
    bool clearError = false,
    bool clearFailed = false,
  }) => ChatState(
    chatId: chatId ?? this.chatId,
    remainingCredits: remainingCredits ?? this.remainingCredits,
    checkingCredits: checkingCredits ?? this.checkingCredits,
    creditUsage: creditUsage ?? this.creditUsage,
    creditsUnavailable: creditsUnavailable ?? this.creditsUnavailable,
    messages: messages ?? this.messages,
    unsentMessageIds: unsentMessageIds ?? this.unsentMessageIds,
    sendingMessageId: sending == false
        ? null
        : sendingMessageId ?? this.sendingMessageId,
    loading: loading ?? this.loading,
    sending: sending ?? this.sending,
    deciding: deciding ?? this.deciding,
    error: clearError ? null : error ?? this.error,
    failedMessageId: clearFailed
        ? null
        : failedMessageId ?? this.failedMessageId,
  );
}

class ChatCubit extends Cubit<ChatState> {
  ChatCubit(this.repository, {String? chatId})
    : super(ChatState(chatId: chatId));
  final ChatsRepository repository;
  bool Function()? isSessionActive;
  bool get _alive => !isClosed && (isSessionActive?.call() ?? true);
  final Map<String, ChatMessage> _unsent = {};
  int _localSequence = 0;
  String? _lastCreditError;
  Future<void> refreshCredits() async {
    if (!_alive) return;
    emit(state.copyWith(checkingCredits: true));
    try {
      final credits = await repository.credits();
      final available = credits['spendable'] ?? credits['total'];
      if (available is! num ||
          !available.isFinite ||
          available < 0 ||
          available != available.truncateToDouble()) {
        throw const ApiFailure(
          kind: FailureKind.server,
          message: 'Could not confirm your AI credits. Please try again.',
        );
      }
      if (_alive) {
        final clearCreditError =
            _lastCreditError != null && state.error == _lastCreditError;
        _lastCreditError = null;
        emit(
          state.copyWith(
            remainingCredits: available.toInt(),
            checkingCredits: false,
            creditsUnavailable: false,
            clearError: clearCreditError,
            creditUsage: AiCreditUsage(credits),
          ),
        );
      }
    } catch (e) {
      if (_alive) {
        _lastCreditError = _error(e);
        emit(
          state.copyWith(
            creditsUnavailable: true,
            checkingCredits: false,
            error: _error(e),
          ),
        );
      }
    }
  }

  Future<void> load() async {
    final id = state.chatId;
    if (id == null || state.sending) return;
    emit(state.copyWith(loading: state.messages.isEmpty, clearError: true));
    try {
      final messages = await repository.messages(id);
      if (_alive && !state.sending) {
        final unanswered = messages.isNotEmpty && messages.last.role == 'USER'
            ? messages.last.id
            : null;
        emit(
          state.copyWith(
            messages: [...messages, ..._unsent.values],
            loading: false,
            failedMessageId: unanswered,
            clearFailed: unanswered == null,
          ),
        );
      }
    } catch (e) {
      if (_alive) emit(state.copyWith(loading: false, error: _error(e)));
    }
  }

  Future<void> send(String text) => _send(text);
  Future<void> sendFiles(String text, List<ChatFile> files) => _send(
    text.isEmpty ? 'Please review the attached files.' : text,
    files: files,
  );
  Future<String> ensureChat(String title) async {
    if (state.chatId case final String id) return id;
    final id = await repository.create(title);
    if (!_alive) throw StateError('Chat was closed');
    emit(state.copyWith(chatId: id));
    return id;
  }

  Future<void> _send(
    String text, {
    ChatMessage? draft,
    List<ChatFile> files = const [],
  }) async {
    text = text.trim();
    if (text.isEmpty || state.sending || state.loading || state.deciding) {
      return;
    }
    if (text.length > 4000) {
      emit(
        state.copyWith(error: 'Messages can contain up to 4,000 characters.'),
      );
      return;
    }
    final local =
        draft ??
        ChatMessage(
          id: 'local-${_localSequence++}',
          role: 'USER',
          text: text,
          createdAt: DateTime.now(),
          files: files,
        );
    _unsent[local.id] = local;
    emit(
      state.copyWith(
        messages: draft == null ? [...state.messages, local] : state.messages,
        unsentMessageIds: _unsent.keys.toSet(),
        sendingMessageId: local.id,
        sending: true,
        clearError: true,
        clearFailed: true,
      ),
    );
    String? messageId;
    try {
      await refreshCredits();
      if (!_alive) return;
      if (!state.canChat) {
        emit(
          state.copyWith(
            sending: false,
            error: state.creditsUnavailable
                ? 'Could not check AI credits. Please retry.'
                : 'Buy AI credits to continue chatting.',
            failedMessageId: local.id,
          ),
        );
        return;
      }
      final id = state.chatId ?? await repository.create(text);
      if (!_alive) return;
      emit(state.copyWith(chatId: id));
      final user = local.files.isEmpty
          ? await repository.send(id, text)
          : await repository.sendFiles(id, text, local.files);
      messageId = user.id;
      if (!_alive) return;
      _unsent.remove(local.id);
      emit(
        state.copyWith(
          messages: [
            for (final message in state.messages)
              if (message.id == local.id)
                user
              else if (message.id != user.id)
                message,
          ],
          unsentMessageIds: _unsent.keys.toSet(),
        ),
      );
      final reply = await repository.respond(id, user.id);
      if (_alive) {
        emit(
          state.copyWith(messages: [...state.messages, reply], sending: false),
        );
      }
    } catch (e) {
      if (_alive) {
        if (e is ApiFailure && e.code == 'AI_CREDITS_REQUIRED') {
          emit(state.copyWith(remainingCredits: 0));
        }
        emit(
          state.copyWith(
            sending: false,
            error: _error(e),
            failedMessageId: messageId ?? local.id,
          ),
        );
      }
    } finally {
      await refreshCredits();
    }
  }

  Future<void> retry({String? messageId}) async {
    messageId ??= state.failedMessageId;
    final draft = _unsent[messageId];
    if (draft != null) {
      await _send(draft.text, draft: draft);
      return;
    }
    final id = state.chatId;
    if (id == null || messageId == null || state.sending) return;
    emit(state.copyWith(sending: true, clearError: true));
    try {
      await refreshCredits();
      if (!_alive) return;
      if (!state.canChat && !repository.hasPendingTurn(messageId)) {
        emit(
          state.copyWith(
            sending: false,
            error: state.creditsUnavailable
                ? 'Could not check AI credits. Please retry.'
                : 'Buy AI credits to continue chatting.',
          ),
        );
        return;
      }
      final reply = await repository.respond(id, messageId);
      if (_alive) {
        emit(
          state.copyWith(
            messages: [
              ...state.messages.where((message) => message.id != reply.id),
              reply,
            ],
            sending: false,
            clearFailed: true,
          ),
        );
      }
    } catch (e) {
      if (_alive) emit(state.copyWith(sending: false, error: _error(e)));
    } finally {
      await refreshCredits();
    }
  }

  Future<bool> decide(
    ChatMessage message,
    ChatProduct product, {
    required bool approve,
  }) async {
    final id = state.chatId;
    if (!_alive || id == null || state.deciding || state.sending) return false;
    emit(state.copyWith(deciding: true, clearError: true));
    try {
      await repository.decide(id, message.id, product.id, approve: approve);
      if (_alive) {
        final messages = state.messages
            .map(
              (entry) => entry.id == message.id
                  ? entry.withDecision(
                      product.id,
                      approve ? 'APPROVED' : 'DECLINED',
                    )
                  : entry,
            )
            .toList();
        emit(state.copyWith(messages: messages, deciding: false));
      }
      return _alive;
    } catch (e) {
      if (_alive) emit(state.copyWith(deciding: false, error: _error(e)));
      return false;
    }
  }

  String _error(Object error) => error is ApiFailure
      ? error.message
      : 'Could not connect to Bonde. Please try again.';
}

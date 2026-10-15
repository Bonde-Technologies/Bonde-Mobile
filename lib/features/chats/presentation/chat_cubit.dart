import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/errors/api_failure.dart';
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
  });
  final String? chatId, error, failedMessageId;
  final List<ChatMessage> messages;
  final bool loading, sending, deciding;
  ChatState copyWith({
    String? chatId,
    List<ChatMessage>? messages,
    bool? loading,
    bool? sending,
    bool? deciding,
    String? error,
    String? failedMessageId,
    bool clearError = false,
    bool clearFailed = false,
  }) => ChatState(
    chatId: chatId ?? this.chatId,
    messages: messages ?? this.messages,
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
  Future<void> load() async {
    final id = state.chatId;
    if (id == null || state.sending) return;
    emit(state.copyWith(loading: state.messages.isEmpty, clearError: true));
    try {
      final messages = await repository.messages(id);
      if (!isClosed) emit(state.copyWith(messages: messages, loading: false));
    } catch (e) {
      if (!isClosed) emit(state.copyWith(loading: false, error: _error(e)));
    }
  }

  Future<void> send(String text) async {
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
    emit(state.copyWith(sending: true, clearError: true, clearFailed: true));
    String? messageId;
    try {
      final id = state.chatId ?? await repository.create(text);
      if (isClosed) return;
      emit(state.copyWith(chatId: id));
      final user = await repository.send(id, text);
      messageId = user.id;
      if (isClosed) return;
      emit(state.copyWith(messages: [...state.messages, user]));
      final reply = await repository.respond(id, user.id);
      if (!isClosed) {
        emit(
          state.copyWith(messages: [...state.messages, reply], sending: false),
        );
      }
    } catch (e) {
      if (!isClosed) {
        emit(
          state.copyWith(
            sending: false,
            error: _error(e),
            failedMessageId: messageId,
          ),
        );
      }
    }
  }

  Future<void> retry() async {
    final id = state.chatId, messageId = state.failedMessageId;
    if (id == null || messageId == null || state.sending) return;
    emit(state.copyWith(sending: true, clearError: true));
    try {
      final reply = await repository.respond(id, messageId);
      if (!isClosed) {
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
      if (!isClosed) emit(state.copyWith(sending: false, error: _error(e)));
    }
  }

  Future<bool> decide(
    ChatMessage message,
    ChatProduct product, {
    required bool approve,
  }) async {
    final id = state.chatId;
    if (id == null || state.deciding || state.sending) return false;
    emit(state.copyWith(deciding: true, clearError: true));
    try {
      await repository.decide(id, message.id, product.id, approve: approve);
      if (!isClosed) {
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
      return true;
    } catch (e) {
      if (!isClosed) emit(state.copyWith(deciding: false, error: _error(e)));
      return false;
    }
  }

  String _error(Object error) => error is ApiFailure
      ? error.message
      : 'Could not connect to Bonde. Please try again.';
}

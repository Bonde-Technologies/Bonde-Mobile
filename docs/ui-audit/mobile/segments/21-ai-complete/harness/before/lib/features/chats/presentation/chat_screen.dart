import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/models/session_state.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_palette.dart';
import '../../../core/widgets/bonde_chat_input_box.dart';
import 'package:bonde/core/widgets/bonde_page_skeleton.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'package:bonde/core/widgets/bonde_snackbar.dart';
import 'package:bonde/core/widgets/error_view.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/passcode/presentation/enter_passcode_screen.dart';
import 'package:bonde/features/wallet/data/wallet_repository.dart';
import '../data/chat_models.dart';
import '../data/chats_repository.dart';
import 'chat_cubit.dart';
import 'chat_payment_screen.dart';
import 'service_orders_screen.dart';
import 'service_purchase_screen.dart';
import 'voice_recording_dialog.dart';
import 'widgets/chat_discovery_card.dart';
import 'widgets/chat_product_card.dart';
import 'widgets/chat_subscription_card.dart';

/// An unsent Home draft plus an optional media-entry intention. Unlike
/// initialQuery this never submits a message merely by opening Chat.
class ChatEntryRequest {
  const ChatEntryRequest({required this.draft, this.action});
  final TextEditingValue draft;
  final ChatEntryAction? action;
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    this.chatId,
    this.initialQuery,
    this.initialAction,
    this.initialDraft,
    this.repository,
    this.cubit,
  });
  final String? chatId, initialQuery;
  final ChatEntryAction? initialAction;
  final TextEditingValue? initialDraft;
  final ChatsRepository? repository;
  final ChatCubit? cubit;
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> with WidgetsBindingObserver {
  late final _cubit =
      widget.cubit ??
      ChatCubit(
        widget.repository ?? ChatsRepository(getIt<ApiClient>()),
        chatId: widget.chatId,
      );
  final _input = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();
  bool _initializing = true;
  bool _mediaBusy = false;
  bool _initialActionHandled = false;
  bool _entryRetired = false;
  SessionCubit? _entrySession;
  int? _entryRevision;
  String? _entryAccount;
  ModalRoute<dynamic>? _entryRoute;
  GoRouter? _entryRouter;
  String? _entryLocation;
  StreamSubscription<SessionState>? _entryChanges;
  bool get _entryActive {
    final state = _entrySession?.state;
    return mounted &&
        !_entryRetired &&
        _entryRoute?.isCurrent == true &&
        _entrySession?.enrollmentRevision == _entryRevision &&
        state is SessionAuthenticated &&
        state.user?.id == _entryAccount &&
        state.user?.isEmailVerified == true &&
        state.passcodeSet == true &&
        (!state.isRestoredSession || state.passcodeUnlocked) &&
        (WidgetsBinding.instance.lifecycleState == null ||
            WidgetsBinding.instance.lifecycleState ==
                AppLifecycleState.resumed);
  }

  void _observeEntry() {
    if ((_entryRoute?.secondaryAnimation?.value ?? 0) > 0 ||
        (_entryRouter != null &&
            _entryRouter!.state.uri.toString() != _entryLocation)) {
      _entryRetired = true;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_entryRoute == null) {
      _entryRoute = ModalRoute.of(context);
      _entryRoute?.secondaryAnimation?.addListener(_observeEntry);
      _entryRouter = GoRouter.maybeOf(context);
      _entryLocation = _entryRouter?.state.uri.toString();
      _entryRouter?.routerDelegate.addListener(_observeEntry);
    }
    if (_entryRoute?.isCurrent == false) _entryRetired = true;
  }

  final List<ChatFile> _files = [];
  void _mediaError(Object error) {
    if (mounted) {
      getIt<UiFeedbackService>().showSnackBar(
        error is ApiFailure
            ? error.message
            : error is FormatException
            ? error.message
            : 'The file could not be processed. Please retry.',
      );
    }
  }

  Future<void> _pickFile() async {
    if (_mediaBusy) return;
    if (_files.length >= 3) {
      _mediaError(
        const FormatException('Send up to three attachments per message.'),
      );
      return;
    }
    setState(() => _mediaBusy = true);
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'webp', 'pdf'],
      );
      if (result.isEmpty || !mounted) return;
      final picked = result.single;
      if ((picked.lengthSync() ?? 0) > 5 * 1024 * 1024) {
        throw const FormatException('Choose an image or PDF up to 5 MB.');
      }
      final type = switch (picked.extension?.toLowerCase()) {
        'jpg' || 'jpeg' => 'image/jpeg',
        'png' => 'image/png',
        'webp' => 'image/webp',
        'pdf' => 'application/pdf',
        _ => throw const FormatException(
          'Choose a JPEG, PNG, WebP or PDF file.',
        ),
      };
      final chat = await _cubit.ensureChat(picked.name);
      final file = await _cubit.repository.uploadFile(
        chat,
        picked.name,
        type,
        await readChatFileBytes(picked.readAsByteStream()),
      );
      if (mounted) {
        setState(() => _files.add(file));
      } else {
        await _cubit.repository.removeFile(chat, file.id);
      }
    } catch (e) {
      _mediaError(e);
    } finally {
      if (mounted) setState(() => _mediaBusy = false);
    }
  }

  Future<void> _voice() async {
    if (_mediaBusy) return;
    final path = await showDialog<String>(
      context: context,
      builder: (_) => const VoiceRecordingDialog(),
    );
    if (path == null || !mounted) return;
    setState(() => _mediaBusy = true);
    ChatFile? audio;
    String? chat;
    try {
      chat = await _cubit.ensureChat('Voice request');
      audio = await _cubit.repository.uploadFile(
        chat,
        'voice.m4a',
        'audio/mp4',
        await File(path).readAsBytes(),
      );
      final text = await _cubit.repository.transcribe(chat, audio.id);
      if (!mounted) return;
      if (text.isEmpty) {
        throw const FormatException(
          'No speech was detected. Please try again.',
        );
      }
      _input.text = [
        _input.text.trim(),
        text,
      ].where((s) => s.isNotEmpty).join(' ');
      _focus.requestFocus();
    } catch (e) {
      _mediaError(e);
    } finally {
      try {
        await File(path).delete();
      } catch (_) {}
      if (chat != null && audio != null) {
        try {
          await _cubit.repository.removeFile(chat, audio.id);
        } catch (_) {}
      }
      if (mounted) setState(() => _mediaBusy = false);
    }
  }

  Future<void> _openFile(ChatFile file) async {
    try {
      final url = await _cubit.repository.fileUrl(
        _cubit.state.chatId!,
        file.id,
      );
      if (!await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      )) {
        throw const FormatException('This file could not be opened.');
      }
    } catch (e) {
      _mediaError(e);
    }
  }

  void _send(String text) {
    if (_files.isEmpty) {
      unawaited(_cubit.send(text));
      return;
    }
    final files = List<ChatFile>.of(_files);
    setState(_files.clear);
    unawaited(_cubit.sendFiles(text, files));
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    walletRevision.addListener(_creditsChanged);
    if (widget.initialAction != null) {
      try {
        _entrySession = context.read<SessionCubit>();
      } on ProviderNotFoundException {
        _entrySession = null;
      }
      _entryRevision = _entrySession?.enrollmentRevision;
      final state = _entrySession?.state;
      _entryAccount = state is SessionAuthenticated ? state.user?.id : null;
      _entryChanges = _entrySession?.stream.listen((state) {
        if (_entrySession?.enrollmentRevision != _entryRevision ||
            state is! SessionAuthenticated ||
            state.user?.id != _entryAccount ||
            state.user?.isEmailVerified != true ||
            state.passcodeSet != true ||
            (state.isRestoredSession && !state.passcodeUnlocked)) {
          _entryRetired = true;
        }
      });
    }
    if (widget.initialDraft != null) _input.value = widget.initialDraft!;
    _initialize();
  }

  void _creditsChanged() => unawaited(_cubit.refreshCredits());

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if ([
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.detached,
    ].contains(state)) {
      _entryRetired = true;
    }
    if (state == AppLifecycleState.resumed) unawaited(_cubit.refreshCredits());
  }

  Future<void> _initialize() async {
    final query = widget.initialQuery?.trim();
    if (widget.chatId == null && query != null && query.isNotEmpty) {
      // Publish the user's first bubble before starting any network work.
      _initializing = false;
      await _cubit.send(query);
      return;
    }
    await Future.wait([
      if (widget.chatId != null) _cubit.load(),
      _cubit.refreshCredits(),
    ]);
    if (!mounted) return;
    setState(() => _initializing = false);
    if (query != null && query.isNotEmpty) await _cubit.send(query);
    if (!_initialActionHandled &&
        widget.initialAction != null &&
        _cubit.state.canChat &&
        _entryActive) {
      _initialActionHandled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_entryActive) return;
        switch (widget.initialAction!) {
          case ChatEntryAction.attachment:
            unawaited(_pickFile());
          case ChatEntryAction.voice:
            unawaited(_voice());
        }
      });
    }
  }

  void _back() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      GoRouter.maybeOf(context)?.go(AppRoutes.home);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    walletRevision.removeListener(_creditsChanged);
    for (final file in _files) {
      if (_cubit.state.chatId case final String id) {
        unawaited(_cubit.repository.removeFile(id, file.id).catchError((_) {}));
      }
    }
    _entryChanges?.cancel();
    _entryRouter?.routerDelegate.removeListener(_observeEntry);
    _entryRoute?.secondaryAnimation?.removeListener(_observeEntry);
    _input.dispose();
    _focus.dispose();
    _scroll.dispose();
    if (widget.cubit == null) _cubit.close();
    super.dispose();
  }

  void _modify(ChatProduct product) {
    _input.text = 'Modify ${product.title} from ${product.merchant}: ';
    _input.selection = TextSelection.collapsed(offset: _input.text.length);
    _focus.requestFocus();
  }

  bool _authenticating = false;
  Future<void> _approve(ChatMessage message, ChatProduct product) async {
    if (_authenticating ||
        _cubit.state.deciding ||
        _cubit.state.sending ||
        product.decision == 'DECLINED') {
      return;
    }
    _authenticating = true;
    var completed = false;
    final validated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => EnterPasscodeScreen(
          allowBiometrics: false,
          reason: 'Confirm your identity to approve this purchase',
          onValidated: (_) {
            if (completed) return;
            completed = true;
            Navigator.pop(context, true);
          },
        ),
      ),
    );
    _authenticating = false;
    if (!mounted || validated != true) return;
    final approved =
        product.decision == 'APPROVED' ||
        await _cubit.decide(message, product, approve: true);
    if (!mounted || !approved) return;
    final receipt = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => ChatPaymentScreen(
          chatId: _cubit.state.chatId!,
          messageId: message.id,
          product: product,
          repository: _cubit.repository,
        ),
      ),
    );
    if (!mounted) return;
    await _cubit.load();
    if (mounted && receipt != null && receipt != 'done') {
      await context.push(
        AppRoutes.transactionDetail.replaceFirst(':id', receipt),
      );
    }
  }

  Future<void> _cancel(ChatMessage message, ChatProduct product) async {
    final cancelled = await _cubit.decide(message, product, approve: false);
    if (mounted && cancelled) {
      getIt<UiFeedbackService>().showSnackBar('Purchase suggestion cancelled');
    }
  }

  Future<void> _select(ChatMessage message, ChatProduct product) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SafeArea(
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * .9,
          ),
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(
            color: Brand.surfaceContainer,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      tooltip: 'Close review',
                      style: IconButton.styleFrom(
                        backgroundColor: Brand.surfaceContainerHigh,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () => Navigator.pop(sheetContext),
                      icon: const Icon(Icons.close, size: 16),
                    ),
                    const Text(
                      'Review purchase',
                      style: TextStyle(
                        color: Brand.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ChatProductCard(
                  product: product,
                  inSheet: true,
                  onApprove: () => Navigator.pop(sheetContext, 'approve'),
                  onModify: () => Navigator.pop(sheetContext, 'modify'),
                  onCancel: () => Navigator.pop(sheetContext, 'cancel'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (!mounted) return;
    if (action == 'approve') await _approve(message, product);
    if (action == 'modify') _modify(product);
    if (action == 'cancel') await _cancel(message, product);
  }

  @override
  Widget build(BuildContext context) => BlocProvider.value(
    value: _cubit,
    child: BlocConsumer<ChatCubit, ChatState>(
      listenWhen: (before, after) =>
          before.error != after.error ||
          before.messages.length != after.messages.length ||
          before.sending != after.sending,
      listener: (context, state) {
        if (state.error != null) {
          getIt<UiFeedbackService>().showSnackBar(
            state.error!,
            type: FeedbackType.error,
          );
        }
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _scroll.hasClients) {
            _scroll.jumpTo(0);
          }
        });
      },
      builder: (context, state) => BondeScaffold(
        title: 'Bonde',
        leading: IconButton(
          tooltip: 'Back',
          onPressed: _back,
          icon: const Icon(Icons.arrow_back),
        ),
        actions: [
          IconButton(
            tooltip: 'Subscriptions and purchases',
            icon: const Icon(Icons.receipt_long_outlined),
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) =>
                    ServiceOrdersScreen(repository: _cubit.repository),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: IconButton(
              tooltip: 'Chat history',
              onPressed: () => context.push(AppRoutes.chatHistory),
              style: IconButton.styleFrom(
                backgroundColor: Brand.surfaceContainer,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: Image.asset(
                'assets/icons/chat/chat.png',
                width: 20,
                height: 20,
                color: Colors.white,
              ),
            ),
          ),
        ],
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      state.checkingCredits
                          ? 'Checking AI credits…'
                          : '${state.remainingCredits ?? 0} AI credits · 1 per paid reply',
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      await context.push('${AppRoutes.profile}/buy-credits');
                      if (mounted) await _cubit.refreshCredits();
                    },
                    child: const Text('Buy credits'),
                  ),
                  if (!state.canChat && !state.checkingCredits)
                    IconButton(
                      tooltip: 'Refresh AI credits',
                      onPressed: _cubit.refreshCredits,
                      icon: const Icon(Icons.refresh),
                    ),
                ],
              ),
            ),
            Expanded(
              child: (_initializing || state.loading)
                  ? const BondePageSkeleton()
                  : state.messages.isEmpty
                  ? state.sending
                        ? const Center(child: CircularProgressIndicator())
                        : state.error != null
                        ? ErrorView(
                            message: state.error!,
                            onRetry: () async {
                              setState(() => _initializing = true);
                              await _initialize();
                            },
                          )
                        : _welcome()
                  : RefreshIndicator(
                      onRefresh: _cubit.load,
                      child: ListView(
                        controller: _scroll,
                        reverse: true,
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(16),
                        children: [
                          for (final message in state.messages)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: message.role == 'USER'
                                  ? Align(
                                      alignment: Alignment.centerRight,
                                      child: Container(
                                        constraints: BoxConstraints(
                                          maxWidth:
                                              MediaQuery.sizeOf(context).width *
                                              .82,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 12,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Brand.surfaceContainer,
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            for (final file in message.files)
                                              TextButton.icon(
                                                onPressed: () =>
                                                    _openFile(file),
                                                icon: Icon(
                                                  file.contentType.startsWith(
                                                        'image/',
                                                      )
                                                      ? Icons.image_outlined
                                                      : Icons
                                                            .description_outlined,
                                                ),
                                                label: Text(
                                                  file.name,
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                            Text(
                                              message.text,
                                              style: const TextStyle(
                                                fontSize: 14,
                                              ),
                                            ),
                                            if (state.unsentMessageIds.contains(
                                              message.id,
                                            )) ...[
                                              const SizedBox(height: 4),
                                              if (state.sendingMessageId ==
                                                  message.id)
                                                const Text(
                                                  'Sending…',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    color:
                                                        Brand.onSurfaceVariant,
                                                  ),
                                                )
                                              else
                                                TextButton(
                                                  onPressed: state.sending
                                                      ? null
                                                      : () => _cubit.retry(
                                                          messageId: message.id,
                                                        ),
                                                  child: const Text(
                                                    'Not sent · Retry',
                                                  ),
                                                ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    )
                                  : Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        _assistantBubble(message.text),
                                        if (message.items.isNotEmpty)
                                          const SizedBox(height: 16),
                                        if (message.discoveries.isNotEmpty) ...[
                                          const SizedBox(height: 16),
                                          ChatDiscoveryList(
                                            results: message.discoveries,
                                          ),
                                        ],
                                        for (final subscription
                                            in message.subscriptions)
                                          ChatSubscriptionCard(
                                            key: ValueKey(
                                              '${message.id}:${subscription.id}',
                                            ),
                                            subscription: subscription,
                                            messageId: message.id,
                                            repository: _cubit.repository,
                                          ),
                                        for (final quote
                                            in message.serviceQuotes)
                                          Card(
                                            child: ListTile(
                                              title: Text('${quote['name']}'),
                                              subtitle: Text(
                                                '${quote['beneficiary']} · ${chatMoney('${quote['total']}', 'NGN')}',
                                              ),
                                              trailing: const Icon(
                                                Icons.chevron_right,
                                              ),
                                              onTap: () => Navigator.of(context)
                                                  .push<void>(
                                                    MaterialPageRoute(
                                                      builder: (_) =>
                                                          ServicePurchaseScreen(
                                                            quote: quote,
                                                            repository: _cubit
                                                                .repository,
                                                          ),
                                                    ),
                                                  ),
                                            ),
                                          ),
                                        if (message.items.length == 1)
                                          ChatProductCard(
                                            product: message.items.single,
                                            busy:
                                                state.deciding || state.sending,
                                            onApprove: () => _approve(
                                              message,
                                              message.items.single,
                                            ),
                                            onModify: () =>
                                                _modify(message.items.single),
                                            onCancel: () => _cancel(
                                              message,
                                              message.items.single,
                                            ),
                                          )
                                        else if (message.items.length > 1)
                                          ChatProductList(
                                            items: message.items,
                                            enabled:
                                                !state.deciding &&
                                                !state.sending,
                                            onSelected: (item) =>
                                                _select(message, item),
                                          ),
                                      ],
                                    ),
                            ),
                          if (state.sending)
                            _assistantBubble(
                              'Searching for the best option…',
                              loading: true,
                            ),
                          if (state.failedMessageId != null && !state.sending)
                            Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: Column(
                                children: [
                                  Text(
                                    state.error ??
                                        'The assistant could not respond.',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Brand.onSurfaceVariant,
                                      fontSize: 13,
                                    ),
                                  ),
                                  TextButton.icon(
                                    onPressed: _cubit.retry,
                                    icon: const Icon(
                                      Icons.refresh_rounded,
                                      size: 18,
                                    ),
                                    label: Text(
                                      state.unsentMessageIds.contains(
                                            state.failedMessageId,
                                          )
                                          ? 'Retry message'
                                          : 'Retry response',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ].reversed.toList(),
                      ),
                    ),
            ),
            if (_mediaBusy)
              const LinearProgressIndicator(
                semanticsLabel: 'Processing attachment or recording',
              ),
            if (_files.isNotEmpty)
              SizedBox(
                height: 52,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final file in _files)
                      Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: InputChip(
                          label: Text(file.name),
                          onDeleted: () {
                            setState(() => _files.remove(file));
                            unawaited(
                              _cubit.repository
                                  .removeFile(_cubit.state.chatId!, file.id)
                                  .catchError(_mediaError),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: BondeChatInputBox(
                controller: _input,
                focusNode: _focus,
                hasAttachments: _files.isNotEmpty,
                enabled:
                    !_mediaBusy &&
                    !_initializing &&
                    !state.loading &&
                    state.canChat &&
                    !state.sending &&
                    !state.deciding &&
                    !state.checkingCredits,
                onSendPressed: _send,
                onAddPressed: _pickFile,
                onMicPressed: _voice,
              ),
            ),
          ],
        ),
      ),
    ),
  );
  Widget _assistantBubble(String text, {bool loading = false}) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.asset('assets/icons/favicon.png', width: 40, height: 40),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Brand.surfaceContainer,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    color: loading ? Brand.onSurfaceVariant : Colors.white,
                    fontSize: 13,
                  ),
                ),
              ),
              if (loading) ...[
                const SizedBox(width: 8),
                const SizedBox.square(
                  dimension: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ],
            ],
          ),
        ),
      ),
    ],
  );
  Widget _welcome() => SingleChildScrollView(
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Image.asset('assets/icons/favicon.png', width: 56, height: 56),
        const SizedBox(height: 24),
        const Text.rich(
          TextSpan(
            children: [
              TextSpan(text: 'Hey there, ready to find your '),
              TextSpan(
                text: 'next purchase',
                style: TextStyle(color: Brand.primary),
              ),
              TextSpan(text: '?'),
            ],
          ),
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            height: 1.3,
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'Things you can do',
          style: TextStyle(color: Brand.onSurfaceVariant, fontSize: 13),
        ),
        const SizedBox(height: 14),
        _suggestion(
          'schedule',
          'Renew cable TV',
          'Compare available cable TV plans',
          'Help me renew my cable TV subscription',
        ),
        _suggestion(
          'graph',
          'Find a product',
          'Compare goods from official merchants',
          'Help me find headphones within my budget',
        ),
        _suggestion(
          'flight',
          'Buy a data plan',
          'Choose a supported mobile data bundle',
          'Show me mobile data plans',
        ),
        _suggestion(
          'schedule',
          'Explore subscriptions',
          'Streaming, music, storage and productivity',
          'Help me choose a streaming, music, storage or productivity subscription',
        ),
      ],
    ),
  );
  Widget _suggestion(
    String icon,
    String title,
    String subtitle,
    String query,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Material(
      color: Brand.surfaceContainer,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _cubit.send(query),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Brand.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Image.asset(
                  'assets/icons/chat/$icon.png',
                  width: 24,
                  height: 24,
                  color: Brand.primary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: Brand.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward,
                size: 16,
                color: Brand.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

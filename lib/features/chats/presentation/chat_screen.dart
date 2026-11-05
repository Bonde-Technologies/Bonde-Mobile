import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/di/di.dart';
import '../../../core/network/api_client.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/services/ui_feedback_service.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/bonde_chat_input_box.dart';
import '../../../core/widgets/bonde_page_skeleton.dart';
import '../../../core/widgets/bonde_scaffold.dart';
import '../../../core/widgets/bonde_snackbar.dart';
import '../../../core/widgets/error_view.dart';
import '../../passcode/presentation/enter_passcode_screen.dart';
import '../../wallet/data/wallet_repository.dart';
import '../data/chat_models.dart';
import '../data/chats_repository.dart';
import 'chat_cubit.dart';
import 'chat_payment_screen.dart';
import 'service_orders_screen.dart';
import 'service_purchase_screen.dart';
import 'widgets/chat_product_card.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    this.chatId,
    this.initialQuery,
    this.repository,
    this.cubit,
  });
  final String? chatId, initialQuery;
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
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    walletRevision.addListener(_creditsChanged);
    _initialize();
  }

  void _creditsChanged() => unawaited(_cubit.refreshCredits());

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_cubit.refreshCredits());
  }

  Future<void> _initialize() async {
    await _cubit.refreshCredits();
    if (widget.chatId != null) await _cubit.load();
    if (widget.initialQuery?.trim().isNotEmpty ?? false) {
      await _cubit.send(widget.initialQuery!);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    walletRevision.removeListener(_creditsChanged);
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
            _scroll.animateTo(
              _scroll.position.maxScrollExtent,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
            );
          }
        });
      },
      builder: (context, state) => BondeScaffold(
        title: 'Bonde',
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
                          : '${state.remainingCredits ?? 0} AI credits · 1 per reply',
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
              child: state.loading
                  ? const BondePageSkeleton()
                  : state.messages.isEmpty
                  ? state.sending
                        ? const Center(child: CircularProgressIndicator())
                        : state.error != null
                        ? ErrorView(message: state.error!, onRetry: _cubit.load)
                        : _welcome()
                  : RefreshIndicator(
                      onRefresh: _cubit.load,
                      child: ListView(
                        controller: _scroll,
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
                                        child: Text(
                                          message.text,
                                          style: const TextStyle(fontSize: 14),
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
                                        for (final result
                                            in message.discoveries)
                                          Card(
                                            child: Padding(
                                              padding: const EdgeInsets.all(14),
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    '${result['title']}',
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                  Text('${result['merchant']}'),
                                                  Text(
                                                    '${result['description']}',
                                                  ),
                                                  const Text(
                                                    'Check current price, stock and delivery at merchant checkout.',
                                                  ),
                                                  TextButton(
                                                    onPressed: () async {
                                                      final url = Uri.tryParse(
                                                        '${result['url']}',
                                                      );
                                                      if (url != null &&
                                                          url.scheme ==
                                                              'https' &&
                                                          url
                                                              .userInfo
                                                              .isEmpty) {
                                                        await launchUrl(
                                                          url,
                                                          mode: LaunchMode
                                                              .externalApplication,
                                                        );
                                                      }
                                                    },
                                                    child: const Text(
                                                      'Open official checkout',
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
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
                                    label: const Text('Retry response'),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: BondeChatInputBox(
                controller: _input,
                focusNode: _focus,
                enabled:
                    state.canChat &&
                    !state.sending &&
                    !state.deciding &&
                    !state.checkingCredits,
                onSendPressed: _cubit.send,
                onAddPressed: () => getIt<UiFeedbackService>().showSnackBar(
                  'You can describe the item or paste its product link.',
                ),
                onMicPressed: () => getIt<UiFeedbackService>().showSnackBar(
                  'Voice input is not available yet. Please type your request.',
                ),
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
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF0E6),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Text(
          'Bonde',
          style: TextStyle(
            color: Color(0xFFD35400),
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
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
        Image.asset('assets/icons/navbar/logomark.png', width: 56, height: 56),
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

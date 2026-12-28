import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/widgets/bonde_page_skeleton.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'package:bonde/core/widgets/bonde_snackbar.dart';
import 'package:bonde/core/widgets/bonde_text_field.dart';
import 'package:bonde/core/widgets/error_view.dart';
import '../data/chat_models.dart';
import '../data/chats_repository.dart';

class ChatHistoryScreen extends StatefulWidget {
  const ChatHistoryScreen({super.key, this.repository});
  final ChatsRepository? repository;
  @override
  State<ChatHistoryScreen> createState() => _ChatHistoryScreenState();
}

class _ChatHistoryScreenState extends State<ChatHistoryScreen> {
  late final _repo = widget.repository ?? ChatsRepository(getIt<ApiClient>());
  final _search = TextEditingController();
  Timer? _debounce;
  List<ChatSummary>? _items;
  String? _error;
  int _request = 0;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final request = ++_request;
    try {
      final items = await _repo.history(query: _search.text);
      if (mounted && request == _request) {
        setState(() {
          _items = items;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted && request == _request) {
        final error = e is ApiFailure
            ? e.message
            : 'Could not load your chat history.';
        setState(() => _error = error);
        getIt<UiFeedbackService>().showSnackBar(
          error,
          type: FeedbackType.error,
        );
      }
    }
  }

  Future<void> _open(String id) async {
    await context.push(AppRoutes.chatDetail.withChatArg(id));
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) => BondeScaffold(
    title: 'Chat History',
    actions: [
      Padding(
        padding: const EdgeInsets.only(right: 16),
        child: IconButton(
          tooltip: 'New chat',
          style: IconButton.styleFrom(
            backgroundColor: Brand.primary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          onPressed: () => context.push(AppRoutes.chat),
          icon: Image.asset(
            'assets/icons/chat/new_chat.png',
            width: 20,
            height: 20,
            color: Colors.white,
          ),
        ),
      ),
    ],
    body: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          BondeTextField(
            controller: _search,
            hint: 'Search history...',
            prefixIcon: Icons.search,
            inputFormatters: [LengthLimitingTextInputFormatter(100)],
            onChanged: (_) {
              _debounce?.cancel();
              _request++;
              _debounce = Timer(const Duration(milliseconds: 300), _load);
            },
          ),
          const SizedBox(height: 20),
          Expanded(
            child: _items == null
                ? _error != null
                      ? ErrorView(message: _error!, onRetry: _load)
                      : const BondePageSkeleton()
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        if (_items!.isEmpty)
                          Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              _search.text.isEmpty
                                  ? 'No chats yet. Start a conversation with Bonde.'
                                  : 'No matching chats.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Brand.onSurfaceVariant,
                              ),
                            ),
                          ),
                        for (final group in ['Today', 'Yesterday', 'Earlier'])
                          if (_items!.any(
                            (item) => _group(item.updatedAt) == group,
                          )) ...[
                            Padding(
                              padding: const EdgeInsets.only(
                                bottom: 10,
                                top: 10,
                              ),
                              child: Text(
                                group,
                                style: const TextStyle(
                                  color: Brand.onSurfaceVariant,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            for (final item in _items!.where(
                              (item) => _group(item.updatedAt) == group,
                            ))
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Material(
                                  color: Brand.surfaceContainer,
                                  borderRadius: BorderRadius.circular(16),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(16),
                                    onTap: () => _open(item.id),
                                    child: Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  item.title,
                                                  style: const TextStyle(
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  'Last active · ${DateFormat('MMM d, h:mm a').format(item.updatedAt.toLocal())}',
                                                  style: const TextStyle(
                                                    color:
                                                        Brand.onSurfaceVariant,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 12),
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
                              ),
                          ],
                        if (_error != null)
                          ErrorView(
                            message: _error!,
                            onRetry: _load,
                            compact: true,
                          ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    ),
  );
  String _group(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final local = date.toLocal();
    if (!local.isBefore(today)) return 'Today';
    if (!local.isBefore(DateTime(now.year, now.month, now.day - 1))) {
      return 'Yesterday';
    }
    return 'Earlier';
  }
}

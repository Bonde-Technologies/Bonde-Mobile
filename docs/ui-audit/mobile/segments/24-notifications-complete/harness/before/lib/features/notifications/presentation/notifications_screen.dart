import 'dart:async';

import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_back_button.dart';
import 'package:bonde/core/widgets/bonde_load_more_indicator.dart';
import 'package:bonde/core/widgets/bonde_refreshable.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'package:bonde/core/widgets/bonde_screen_background.dart';
import 'package:bonde/core/widgets/bonde_segmented_control.dart';
import 'package:bonde/core/widgets/bonde_snackbar.dart';
import 'package:bonde/core/widgets/empty_state.dart';
import 'package:bonde/core/widgets/error_view.dart';
import 'package:bonde/core/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/notifications/notification_models.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/features/finance/finance_confirmation.dart';
import '../data/notification_item.dart';
import '../data/notifications_repository.dart';
import '../notification_cubit.dart';
import 'notification_card.dart';

/// The in-app notification feed: All/Unread tabs (server-filtered), a
/// paged, pull-to-refreshable list of cards, and — only on notifications whose
/// metadata is an approval record — Approve/Decline actions wired to
/// passcode-bound finance authorization commands.
///
/// `GET /notifications` sorts by `createdAt desc`; `filter=status:UNREAD`
/// narrows the Unread tab server-side and the rendered list is additionally
/// filtered so an optimistic mark-read disappears immediately.
///
/// Follows the `HomeScreen` pattern: pass [cubit] to supply one, or leave it
/// null to have the screen resolve a `getIt` instance (never disposed — the
/// cubit is an app-scoped singleton).
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key, this.cubit});

  final NotificationCubit? cubit;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  /// How far from the bottom the list must be to trigger the next page.
  static const double _pageLead = 300;

  late final NotificationCubit _cubit;
  final ScrollController _scrollController = ScrollController();
  bool _showUnread = false;

  /// Decision currently in flight: notification id + which button was pressed,
  /// so that card's Approve/Decline spins while both are disabled.
  String? _actingItemId;
  bool? _actingDecision;

  String? get _filter => _showUnread ? 'status:UNREAD' : null;

  @override
  void initState() {
    super.initState();
    _cubit = widget.cubit ?? getIt<NotificationCubit>();
    _cubit.load();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.extentAfter < context.dsH(_pageLead)) {
      _cubit.loadMore();
    }
  }

  void _switchTab(bool showUnread) {
    if (_showUnread == showUnread) return;
    setState(() => _showUnread = showUnread);
    _cubit.load(filter: _filter);
  }

  Future<void> _openNotification(NotificationItem item) async {
    await _cubit.markRead(item);
    if (!mounted) return;
    final metadata = item.metadata ?? const <String, dynamic>{};
    final route = NotificationDeepLink(
      entityType: '${metadata['entityType'] ?? ''}',
      entityId: '${metadata['entityId'] ?? ''}',
    ).resolveRoute();
    if (route != AppRoutes.notifications) await context.push(route);
  }

  Future<void> _handleDecision(
    NotificationItem item, {
    required bool approve,
  }) async {
    final approvalId = item.metadata?['entityId'] as String?;
    if (approvalId == null) return;
    final passcode = await confirmFinance(context);
    if (!mounted || passcode == null) return;

    setState(() {
      _actingItemId = item.id;
      _actingDecision = approve;
    });
    try {
      await getIt<NotificationsRepository>().decideApproval(
        approvalId: approvalId,
        passcode: passcode,
        approve: approve,
      );
      await _cubit.markRead(item);
      if (!mounted) return;
      getIt<UiFeedbackService>().showSnackBar(
        approve
            ? 'Retry the matching purchase within five minutes.'
            : 'Approval declined.',
        type: FeedbackType.success,
      );
      unawaited(_cubit.load(filter: _filter));
    } on ApiFailure catch (failure) {
      if (!mounted) return;
      getIt<UiFeedbackService>().showSnackBar(
        failure.message,
        type: FeedbackType.error,
      );
    } finally {
      if (mounted) {
        setState(() {
          _actingItemId = null;
          _actingDecision = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => BondeScaffold(
    title: 'Notifications',
    leading: Center(
      child: BondeBackButton(
        onPressed: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go(AppRoutes.home);
          }
        },
      ),
    ),
    centerTitle: true,
    background: const BondeBlurBackground(),
    body: BlocProvider<NotificationCubit>.value(
      value: _cubit,
      child: BlocListener<NotificationCubit, NotificationsState>(
        listener: (context, state) {
          if (state is NotificationsLoaded && state.error != null) {
            getIt<UiFeedbackService>().showSnackBar(
              state.error!,
              type: FeedbackType.error,
            );
          }
        },
        child: BlocBuilder<NotificationCubit, NotificationsState>(
          builder: (context, state) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _buildTabs(context, state),
              Expanded(child: _buildBody(state)),
            ],
          ),
        ),
      ),
    ),
  );

  /// Pinned above the list so the filter stays reachable while the feed
  /// loads, fails or scrolls — mirrors the tab bar in the design.
  Widget _buildTabs(BuildContext context, NotificationsState state) {
    final items = state is NotificationsLoaded
        ? state.items
        : const <NotificationItem>[];
    final unreadCount = items.where((item) => item.isUnread).length;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.dsW(20),
        context.dsH(12),
        context.dsW(20),
        context.dsH(8),
      ),
      child: BondeSegmentedTabs(
        options: <BondeSegmentOption>[
          const BondeSegmentOption('All Notifications'),
          BondeSegmentOption('Unread', badge: unreadCount),
        ],
        selectedIndex: _showUnread ? 1 : 0,
        onChanged: (index) => _switchTab(index == 1),
      ),
    );
  }

  Widget _buildBody(NotificationsState state) => switch (state) {
    NotificationsInitial() ||
    NotificationsLoading() => const _NotificationsSkeleton(),
    NotificationsFailure(:final failure) => ErrorView(
      message: failure.message,
      onRetry: () => _cubit.load(filter: _filter),
    ),
    NotificationsLoaded() => _buildFeed(state),
  };

  Widget _buildFeed(NotificationsLoaded state) {
    final items = _showUnread
        ? state.items.where((item) => item.isUnread).toList()
        : state.items;

    return BondeRefreshable(
      onRefresh: () => _cubit.load(filter: _filter),
      controller: _scrollController,
      padding: EdgeInsets.symmetric(
        horizontal: context.dsW(20),
        vertical: context.dsH(12),
      ),
      child: items.isEmpty
          ? const _FeedEmpty()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                for (final item in items) ...<Widget>[
                  NotificationCard(
                    key: ValueKey<String>(item.id),
                    item: item,
                    isApproving:
                        _actingItemId == item.id && _actingDecision == true,
                    isDeclining:
                        _actingItemId == item.id && _actingDecision == false,
                    onTap: () => _openNotification(item),
                    onApprove: () => _handleDecision(item, approve: true),
                    onDecline: () => _handleDecision(item, approve: false),
                  ),
                  SizedBox(height: context.dsH(12)),
                ],
                if (state.hasMore)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: context.dsH(8)),
                    child: const BondeLoadMoreIndicator(),
                  ),
              ],
            ),
    );
  }
}

/// Shimmering placeholder shown on the first load, mirroring the card rows of
/// the feed (icon tile + title/content/time) so the screen does not pop.
class _NotificationsSkeleton extends StatelessWidget {
  const _NotificationsSkeleton();

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.symmetric(
      horizontal: context.dsW(20),
      vertical: context.dsH(12),
    ),
    child: Column(
      children: <Widget>[
        for (int i = 0; i < 5; i++) ...<Widget>[
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
              context.dsW(16),
              context.dsH(14),
              context.dsW(16),
              context.dsH(14),
            ),
            decoration: BoxDecoration(
              color: Brand.surfaceContainer,
              borderRadius: BorderRadius.circular(context.dsR(16)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SkeletonBox(
                  width: context.dsW(44),
                  height: context.dsW(44),
                  radius: context.dsR(14),
                ),
                SizedBox(width: context.dsW(12)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      SkeletonBox(height: context.dsH(14)),
                      SizedBox(height: context.dsH(8)),
                      SkeletonBox(height: context.dsH(12)),
                      SizedBox(height: context.dsH(8)),
                      SkeletonBox(
                        width: context.dsW(120),
                        height: context.dsH(12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: context.dsH(12)),
        ],
      ],
    ),
  );
}

/// Deliberately distinct from an error state; still inside the refreshable so
/// pull-to-refresh stays reachable on a full empty screen.
class _FeedEmpty extends StatelessWidget {
  const _FeedEmpty();

  @override
  Widget build(BuildContext context) => const EmptyState(
    icon: Icons.notifications_none_rounded,
    title: "You're all caught up",
    subtitle: 'New updates will show up here.',
  );
}

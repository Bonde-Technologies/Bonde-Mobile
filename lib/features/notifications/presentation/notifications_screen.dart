import 'dart:async';

import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/notifications/push_session_sync.dart';
import 'package:bonde/core/services/profile_preferences.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_back_button.dart';
import 'package:bonde/core/widgets/bonde_refreshable.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'package:bonde/core/widgets/bonde_snackbar.dart';
import 'package:bonde/core/widgets/empty_state.dart';
import 'package:bonde/core/widgets/error_view.dart';
import 'package:bonde/core/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/notifications/notification_models.dart';
import '../../../core/router/app_routes.dart';
import '../../approvals/presentation/approval_action_owner.dart';
import '../data/notification_item.dart';
import '../notification_cubit.dart';
import 'notification_card.dart';


/// The in-app notification feed: All/Unread tabs (server-filtered), a
/// paged, pull-to-refreshable list of cards. Approval alerts open the existing
/// owned Approval Center review and passcode flow; notification metadata never
/// authorizes a financial decision.
///
/// `GET /notifications` sorts by `createdAt desc`; `filter=status:UNREAD`
/// narrows the Unread tab server-side and the rendered list is additionally
/// filtered after the server confirms a read.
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

class _NotificationsScreenState extends State<NotificationsScreen>
    with WidgetsBindingObserver {
  /// How far from the bottom the list must be to trigger the next page.
  static const double _pageLead = 300;

  late final NotificationCubit _cubit;
  final ScrollController _scrollController = ScrollController();
  bool _showUnread = false;

  /// Decision currently in flight: notification id + which button was pressed,
  /// so that card's Approve/Decline spins while both are disabled.
  String? _actingItemId;
  ApprovalActionOwner? _owner;
  ApprovalSessionLease? _lease;
  StreamSubscription<dynamic>? _sessionChanges;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_lease != null) return;
    _lease = ApprovalSessionLease(context);
    _resyncPush();
    _sessionChanges = _lease!.changes?.listen((_) {
      if (_lease?.active != true) {
        _owner?.retire();
        _cubit.reset();
      }
    });
  }

  void _resyncPush() {
    if (_lease?.active != true ||
        ProfilePreferences.instance.value['pushEnabled'] == false ||
        !getIt.isRegistered<PushSessionSync>()) {
      return;
    }
    // Rechecks existing OS consent after returning from device settings.
    // PushSessionSync never requests the permission dialog.
    unawaited(getIt<PushSessionSync>().start());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _lease?.active == true &&
        ModalRoute.of(context)?.isCurrent == true) {
      _resyncPush();
      unawaited(_cubit.load(filter: _filter));
    }
  }

  String? get _filter => _showUnread ? 'status:UNREAD' : null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _cubit = widget.cubit ?? getIt<NotificationCubit>();
    _cubit.load();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _owner?.dispose();
    _sessionChanges?.cancel();
    _cubit.detachFeed();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final state = _cubit.state;
    if (state is! NotificationsLoaded ||
        state.error != null ||
        state.loadingMore) {
      return;
    }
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
    if (_actingItemId != null) return;
    final owner = _owner = ApprovalActionOwner(context);
    if (!owner.active) {
      owner.dispose();
      _owner = null;
      return;
    }
    setState(() => _actingItemId = item.id);
    try {
      await _cubit.markRead(item);
      if (!owner.active) return;
      final metadata = item.metadata ?? const <String, dynamic>{};
      final route = NotificationDeepLink(
        entityType: metadata['entityType'] is String
            ? metadata['entityType'] as String
            : '',
        entityId: metadata['entityId'] is String
            ? metadata['entityId'] as String
            : '',
      ).resolveRoute();
      if (route != AppRoutes.notifications) {
        await owner.navigate(() => context.push<Object?>(route));
      } else {
        await owner.navigate(
          () => showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            useSafeArea: true,
            builder: (context) => SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                24,
                24,
                24,
                24 + MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  Text(item.content, style: const TextStyle(height: 1.5)),
                  const SizedBox(height: 24),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'),
                  ),
                ],
              ),
            ),
          ),
        );
      }
      if (owner.active) await _cubit.load(filter: _filter);
    } finally {
      owner.dispose();
      if (identical(_owner, owner)) _owner = null;
      if (mounted) setState(() => _actingItemId = null);
    }
  }

  Future<void> _markAllRead() async {
    if (_lease?.active != true || _actingItemId != null || _cubit.writing) {
      return;
    }
    setState(() => _actingItemId = 'all');
    try {
      await _cubit.markAllRead();
    } finally {
      if (mounted) setState(() => _actingItemId = null);
    }
  }

  @override
  Widget build(BuildContext context) => BondeScaffold(
    title: 'Notification',
    actions: [
      PopupMenuButton<String>(
        tooltip: _actingItemId == 'all'
            ? 'Updating read status'
            : 'Notification actions',
        enabled: _actingItemId == null,
        icon: Icon(
          _actingItemId == 'all' ? Icons.hourglass_empty : Icons.more_horiz,
        ),
        onSelected: (_) => unawaited(_markAllRead()),
        itemBuilder: (_) => [
          PopupMenuItem(
            value: 'read-all',
            enabled: _cubit.state is NotificationsLoaded && !_cubit.writing,
            child: const Text('Mark all as read'),
          ),
        ],
      ),
    ],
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
  Widget _buildTabs(BuildContext context, NotificationsState state) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
    child: ValueListenableBuilder<int?>(
      valueListenable: _cubit.unreadCount,
      builder: (context, count, _) => Column(
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFF232225),
              borderRadius: BorderRadius.circular(12),
            ),
            child: LayoutBuilder(
              builder: (context, bounds) => Wrap(
                children: [
                  for (final tab in [false, true])
                    SizedBox(
                      width: MediaQuery.textScalerOf(context).scale(14) > 20
                          ? bounds.maxWidth
                          : bounds.maxWidth / 2,
                      child: Semantics(
                        selected: _showUnread == tab,
                        child: TextButton(
                          style: TextButton.styleFrom(
                            minimumSize: const Size(44, 44),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 12,
                            ),
                            backgroundColor: _showUnread == tab
                                ? const Color(0xFF35251F)
                                : Colors.transparent,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(9),
                            ),
                          ),
                          onPressed: () => _switchTab(tab),
                          child: Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            children: [
                              Text(
                                tab ? 'Unread' : 'All Notifications',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (tab && count != null && count > 0)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: const BoxDecoration(
                                    color: Brand.primary,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    '$count',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (count == null && state is NotificationsLoaded)
            TextButton(
              onPressed: _cubit.refreshUnread,
              child: const Text('Unread count unavailable · Retry'),
            ),
        ],
      ),
    ),
  );

  Widget _buildBody(NotificationsState state) => switch (state) {
    NotificationsInitial() ||
    NotificationsLoading() => const _NotificationsSkeleton(),
    NotificationsFailure(:final failure) => SingleChildScrollView(
      child: ErrorView(
        message: failure.message,
        onRetry: () => _cubit.load(filter: _filter),
      ),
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
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: context.dsH(12)),
      child: items.isEmpty
          ? const _FeedEmpty()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                for (final item in items) ...<Widget>[
                  NotificationCard(
                    key: ValueKey<String>(item.id),
                    item: item,
                    isApproving: _actingItemId != null,
                    onTap: () => _openNotification(item),
                    onApprove: () => _openNotification(item),
                    onDecline: () => _openNotification(item),
                  ),
                  SizedBox(height: context.dsH(12)),
                ],
                if (state.error != null) ...[
                  Text(
                    state.error!,
                    style: const TextStyle(color: Brand.onSurfaceVariant),
                  ),
                  TextButton(
                    onPressed: () => _cubit.load(filter: _filter),
                    child: const Text('Refresh notifications'),
                  ),
                ],
                if (state.hasMore)
                  SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      onPressed: state.loadingMore || _actingItemId != null
                          ? null
                          : _cubit.loadMore,
                      child: Text(
                        state.loadingMore ? 'Loading more…' : 'Load more',
                      ),
                    ),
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
    padding: EdgeInsets.symmetric(horizontal: 16, vertical: context.dsH(12)),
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

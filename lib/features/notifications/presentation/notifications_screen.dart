import 'dart:async';

import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_refreshable.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'package:bonde/core/widgets/bonde_screen_background.dart';
import 'package:bonde/core/widgets/bonde_snackbar.dart';
import 'package:bonde/core/widgets/empty_state.dart';
import 'package:bonde/core/widgets/error_view.dart';
import 'package:bonde/core/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/notification_item.dart';
import '../data/notifications_repository.dart';
import '../notification_cubit.dart';
import 'notification_card.dart';

/// The in-app notification feed: All/Unread tabs (server-filtered), a
/// paged, pull-to-refreshable list of cards, and — only on notifications whose
/// metadata is an approval record — Approve/Decline actions wired to
/// `PATCH /approvals/:id`.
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
    if (_scrollController.position.extentAfter < _pageLead) {
      _cubit.loadMore();
    }
  }

  void _switchTab(bool showUnread) {
    if (_showUnread == showUnread) return;
    setState(() => _showUnread = showUnread);
    _cubit.load(filter: _filter);
  }

  Future<void> _handleDecision(
    NotificationItem item, {
    required bool approve,
  }) async {
    final approvalId = item.metadata?['entityId'] as String?;
    if (approvalId == null) return;

    setState(() {
      _actingItemId = item.id;
      _actingDecision = approve;
    });
    try {
      await getIt<NotificationsRepository>().decideApproval(
        approvalId: approvalId,
        approve: approve,
      );
      if (!mounted) return;
      getIt<UiFeedbackService>().showSnackBar(
        approve ? 'Approval recorded.' : 'Approval declined.',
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
      child: _NotificationTabs(
        selectedUnread: _showUnread,
        unreadCount: unreadCount,
        onChanged: _switchTab,
      ),
    );
  }

  Widget _buildBody(NotificationsState state) => switch (state) {
    NotificationsInitial() || NotificationsLoading() => const _NotificationsSkeleton(),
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
                    onTap: () => _cubit.markRead(item),
                    onApprove: () => _handleDecision(item, approve: true),
                    onDecline: () => _handleDecision(item, approve: false),
                  ),
                  SizedBox(height: context.dsH(12)),
                ],
                if (state.hasMore)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: context.dsH(8)),
                    child: const Center(
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.4),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

/// All Notifications / Unread segmented control with an unread-count badge.
class _NotificationTabs extends StatelessWidget {
  const _NotificationTabs({
    required this.selectedUnread,
    required this.unreadCount,
    required this.onChanged,
  });

  final bool selectedUnread;
  final int unreadCount;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(context.dsW(4)),
    decoration: BoxDecoration(
      color: Brand.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(context.dsR(22)),
    ),
    child: Row(
      children: <Widget>[
        _TabSegment(
          label: 'All Notifications',
          selected: !selectedUnread,
          onTap: () => onChanged(false),
        ),
        SizedBox(width: context.dsW(4)),
        _TabSegment(
          label: 'Unread',
          selected: selectedUnread,
          badge: unreadCount,
          onTap: () => onChanged(true),
        ),
      ],
    ),
  );
}

class _TabSegment extends StatelessWidget {
  const _TabSegment({
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge = 0,
  });

  final String label;
  final bool selected;
  final int badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        padding: EdgeInsets.symmetric(
          vertical: context.dsH(10),
          horizontal: context.dsW(8),
        ),
        decoration: BoxDecoration(
          color: selected ? Brand.primaryContainer : Colors.transparent,
          borderRadius: BorderRadius.circular(context.dsR(18)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected
                      ? Brand.onPrimaryContainer
                      : Brand.onSurfaceVariant,
                  fontSize: context.dsSp(14),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (badge > 0) ...<Widget>[
              SizedBox(width: context.dsW(8)),
              Container(
                constraints: BoxConstraints(minWidth: context.dsW(22)),
                padding: EdgeInsets.symmetric(
                  horizontal: context.dsW(6),
                  vertical: context.dsH(2),
                ),
                decoration: const BoxDecoration(
                  color: Brand.primary,
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                ),
                child: Text(
                  '$badge',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Brand.onPrimary,
                    fontSize: context.dsSp(12),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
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
                      SkeletonBox(width: context.dsW(120), height: context.dsH(12)),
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
import 'dart:async';

import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/date_helpers.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_load_more_indicator.dart';
import 'package:bonde/core/widgets/bonde_refreshable.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'package:bonde/core/widgets/bonde_screen_background.dart';
import 'package:bonde/core/widgets/bonde_segmented_control.dart';
import 'package:bonde/core/widgets/bonde_snackbar.dart';
import 'package:bonde/core/widgets/empty_state.dart';
import 'package:bonde/core/widgets/error_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:bonde/features/finance/finance_confirmation.dart';
import '../approval_center_cubit.dart';
import '../data/approval_item.dart';
import 'widgets/approval_card.dart';
import 'widgets/approval_skeletons.dart';

/// Approval Center list: All/Pending/Approved/Declined tabs (server-filtered),
/// a grouped pull-to-refreshable feed, infinite scroll and inline decisions
/// that optimistically re-tint a card via `PATCH /approvals/:id`.
///
/// Follows the notifications screen pattern: pass [cubit] to supply one, or
/// leave it null to resolve the app-scoped singleton from `getIt`.
class ApprovalCenterScreen extends StatefulWidget {
  const ApprovalCenterScreen({super.key, this.cubit});

  final ApprovalCenterCubit? cubit;

  @override
  State<ApprovalCenterScreen> createState() => _ApprovalCenterScreenState();
}

class _ApprovalCenterScreenState extends State<ApprovalCenterScreen> {
  static const double _pageLead = 300;

  late final ApprovalCenterCubit _cubit;
  final ScrollController _scrollController = ScrollController();
  ApprovalCenterFilter _filter = ApprovalCenterFilter.all;

  /// Decision currently in flight: approval id + which button was pressed.
  String? _actingItemId;
  bool? _actingDecision;

  @override
  void initState() {
    super.initState();
    _cubit = widget.cubit ?? getIt<ApprovalCenterCubit>();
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

  void _switchFilter(int index) {
    final filter = ApprovalCenterFilter.values[index];
    if (_filter == filter) return;
    setState(() => _filter = filter);
    _cubit.load(filter: filter.backendFilter);
  }

  Future<void> _handleDecision(
    ApprovalItem item, {
    required bool approve,
  }) async {
    final passcode = await confirmFinance(context);
    if (!mounted || passcode == null) return;
    setState(() {
      _actingItemId = item.id;
      _actingDecision = approve;
    });
    final ok = await _cubit.decide(item, approve: approve, passcode: passcode);
    if (!mounted) return;
    getIt<UiFeedbackService>().showSnackBar(
      ok
          ? (approve
                ? 'Retry this purchase at the merchant within five minutes.'
                : 'Approval declined.')
          : 'Could not record the decision.',
      type: ok ? FeedbackType.success : FeedbackType.error,
    );
    setState(() {
      _actingItemId = null;
      _actingDecision = null;
    });
  }

  @override
  Widget build(BuildContext context) => BondeScaffold(
    title: 'Approval Center',
    centerTitle: true,
    background: const BondeBlurBackground(),
    body: BlocProvider<ApprovalCenterCubit>.value(
      value: _cubit,
      child: BlocListener<ApprovalCenterCubit, ApprovalCenterState>(
        listener: (context, state) {
          if (state is ApprovalCenterLoaded && state.error != null) {
            getIt<UiFeedbackService>().showSnackBar(
              state.error!,
              type: FeedbackType.error,
            );
          }
        },
        child: BlocBuilder<ApprovalCenterCubit, ApprovalCenterState>(
          builder: (context, state) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _buildTabs(),
              Expanded(child: _buildBody(state)),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _buildTabs() => Padding(
    padding: EdgeInsets.fromLTRB(
      context.dsW(20),
      context.dsH(12),
      context.dsW(20),
      context.dsH(8),
    ),
    child: BondeSegmentedTabs(
      options: const <BondeSegmentOption>[
        BondeSegmentOption('All'),
        BondeSegmentOption('Pending'),
        BondeSegmentOption('Approved'),
        BondeSegmentOption('Declined'),
      ],
      selectedIndex: _filter.index,
      onChanged: _switchFilter,
    ),
  );

  Widget _buildBody(ApprovalCenterState state) => switch (state) {
    ApprovalCenterInitial() ||
    ApprovalCenterLoading() => const ApprovalListSkeleton(),
    ApprovalCenterFailure(:final failure) => ErrorView(
      message: failure.message,
      onRetry: () => _cubit.load(filter: _filter.backendFilter),
    ),
    ApprovalCenterLoaded() => _buildFeed(state),
  };

  Widget _buildFeed(ApprovalCenterLoaded state) => BondeRefreshable(
    onRefresh: () => _cubit.load(filter: _filter.backendFilter),
    controller: _scrollController,
    padding: EdgeInsets.symmetric(
      horizontal: context.dsW(20),
      vertical: context.dsH(12),
    ),
    child: state.items.isEmpty
        ? const _FeedEmpty()
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              for (final section in _grouped(state.items).entries) ...<Widget>[
                if (section.key.isNotEmpty) _SectionHeader(section.key),
                for (final item in section.value) ...<Widget>[
                  ApprovalCard(
                    key: ValueKey<String>(item.id),
                    item: item,
                    isApproving:
                        _actingItemId == item.id && _actingDecision == true,
                    isDeclining:
                        _actingItemId == item.id && _actingDecision == false,
                    onTap: () =>
                        context.push(AppRoutes.approvalDetail.withArg(item.id)),
                    onApprove: () => _handleDecision(item, approve: true),
                    onDecline: () => _handleDecision(item, approve: false),
                  ),
                  SizedBox(height: context.dsH(12)),
                ],
              ],
              if (state.hasMore)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: context.dsH(8)),
                  child: const BondeLoadMoreIndicator(),
                ),
            ],
          ),
  );

  /// Groups a created-desc feed under Today / Yesterday / date labels while
  /// preserving first-seen order.
  static Map<String, List<ApprovalItem>> _grouped(List<ApprovalItem> items) {
    final groups = <String, List<ApprovalItem>>{};
    for (final item in items) {
      groups
          .putIfAbsent(DateHelpers.relative(item.createdAt), () => [])
          .add(item);
    }
    return groups;
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: context.dsH(4), bottom: context.dsH(8)),
    child: Text(
      label.toUpperCase(),
      style: TextStyle(
        color: Brand.onSurfaceVariant,
        fontSize: context.dsSp(12),
        fontWeight: FontWeight.w700,
        letterSpacing: 0.4,
      ),
    ),
  );
}

/// Deliberately distinct from an error state; still inside the refreshable so
/// pull-to-refresh stays reachable on a full empty screen.
class _FeedEmpty extends StatelessWidget {
  const _FeedEmpty();

  @override
  Widget build(BuildContext context) => const EmptyState(
    icon: Icons.fact_check_outlined,
    title: 'No approvals yet',
    subtitle: 'Approval requests from your cards will show up here.',
  );
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/di.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/services/ui_feedback_service.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/date_helpers.dart';
import '../../../core/widgets/bonde_load_more_indicator.dart';
import '../../../core/widgets/bonde_refreshable.dart';
import '../../../core/widgets/bonde_snackbar.dart';
import '../../../core/widgets/empty_state.dart';
import '../approval_center_cubit.dart';
import '../data/approval_item.dart';
import 'approval_action_owner.dart';
import 'widgets/approval_card.dart';
import 'widgets/approval_design.dart';
import 'widgets/approval_skeletons.dart';

class ApprovalCenterScreen extends StatefulWidget {
  const ApprovalCenterScreen({super.key, this.cubit});
  final ApprovalCenterCubit? cubit;
  @override
  State<ApprovalCenterScreen> createState() => _ApprovalCenterScreenState();
}

class _ApprovalCenterScreenState extends State<ApprovalCenterScreen>
    with WidgetsBindingObserver {
  late ApprovalCenterCubit _cubit;
  final _scroll = ScrollController(), _token = Object();
  StreamSubscription<dynamic>? _sessionChanges;
  Timer? _expiry;
  String? _sessionKey, _actingId;
  bool? _decision;
  bool _navigating = false;
  ApprovalCenterFilter _filter = ApprovalCenterFilter.all;
  @override
  void initState() {
    super.initState();
    _cubit = widget.cubit ?? getIt<ApprovalCenterCubit>();
    _bindSession();
    _sessionChanges = ApprovalSessionLease(
      context,
    ).changes?.listen((_) => _bindSession());
    _scroll.addListener(_onScroll);
    WidgetsBinding.instance.addObserver(this);
  }

  void _bindSession() {
    final lease = ApprovalSessionLease(context);
    if (!lease.active) {
      _cubit.detachOwner(_token);
      _sessionKey = null;
      return;
    }
    final key = '${lease.account}:${lease.revision}';
    if (key == _sessionKey) return;
    _sessionKey = key;
    _cubit.attachOwner(
      _token,
      lease.account!,
      lease.revision!,
      () => lease.active,
    );
    _filter = ApprovalCenterFilter.values.firstWhere(
      (f) => f.backendFilter == _cubit.filter,
      orElse: () => ApprovalCenterFilter.all,
    );
    unawaited(_refresh());
  }

  Future<void> _refresh() => _cubit.load(filter: _filter.backendFilter);
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sessionChanges?.cancel();
    _expiry?.cancel();
    _cubit.detachOwner(_token);
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        mounted &&
        ModalRoute.of(context)?.isCurrent == true) {
      unawaited(_refresh());
    }
  }

  void _onScroll() {
    if (_scroll.hasClients && _scroll.position.extentAfter < 300) {
      unawaited(_cubit.loadMore());
    }
  }

  void _switchFilter(int index) {
    if (_actingId != null ||
        _navigating ||
        !ApprovalSessionLease(context).active) {
      return;
    }
    final next = ApprovalCenterFilter.values[index];
    if (next == _filter) return;
    setState(() => _filter = next);
    unawaited(_refresh());
  }

  Future<void> _openDetail(ApprovalItem item) async {
    if (_navigating || _actingId != null) return;
    final owner = ApprovalActionOwner(context);
    if (!owner.active) {
      owner.dispose();
      return;
    }
    _navigating = true;
    try {
      await owner.navigate<Object?>(
        () => context.push(AppRoutes.approvalDetail.withArg(item.id)),
      );
      if (owner.active) await _refresh();
    } finally {
      owner.dispose();
      _navigating = false;
    }
  }

  Future<void> _handleDecision(
    ApprovalItem item, {
    required bool approve,
  }) async {
    if (_actingId != null ||
        _navigating ||
        item.status != ApprovalStatus.pending) {
      return;
    }
    if (approve && item.thresholdWarning) {
      await _openDetail(item);
      return;
    }
    final owner = ApprovalActionOwner(context);
    if (!owner.active) {
      owner.dispose();
      return;
    }
    setState(() {
      _actingId = item.id;
      _decision = approve;
    });
    try {
      final passcode = await confirmOwnedApprovalAction(
        context,
        owner,
        reason:
            '${approve ? 'Allow one matching merchant retry for' : 'Decline'} ${item.title}, ${item.amountDisplay}. Approval does not complete payment.',
      );
      if (!mounted || !owner.active || passcode == null) return;
      final ok = await withApprovalAction(
        owner,
        () => _cubit.decide(item, approve: approve, passcode: passcode),
      );
      if (!owner.active) return;
      if (ok) {
        getIt<UiFeedbackService>().showSnackBar(
          approve
              ? 'Approval recorded. Payment is not completed here. Check the merchant outcome and recorded retry window.'
              : 'Approval declined.',
          type: FeedbackType.success,
        );
      }
    } finally {
      owner.dispose();
      if (mounted) {
        setState(() {
          _actingId = null;
          _decision = null;
        });
      }
    }
  }

  void _scheduleExpiry(List<ApprovalItem> items) {
    _expiry?.cancel();
    final future =
        items
            .where(
              (i) =>
                  i.status == ApprovalStatus.approved &&
                  i.approvalExpiresAt?.isAfter(DateTime.now()) == true,
            )
            .map((i) => i.approvalExpiresAt!)
            .toList()
          ..sort();
    if (future.isEmpty) return;
    _expiry = Timer(future.first.difference(DateTime.now()), () {
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        unawaited(_refresh());
      }
    });
  }

  @override
  Widget build(BuildContext context) => ApprovalScaffold(
    title: 'Approval Center',
    body: BlocProvider<ApprovalCenterCubit>.value(
      value: _cubit,
      child: BlocConsumer<ApprovalCenterCubit, ApprovalCenterState>(
        listener: (context, state) {
          if (state is ApprovalCenterLoaded) {
            _scheduleExpiry(state.items);
            if (state.error != null &&
                state.items.isNotEmpty &&
                ModalRoute.of(context)?.isCurrent == true) {
              getIt<UiFeedbackService>().showSnackBar(
                state.error!,
                type: FeedbackType.error,
              );
            }
          }
        },
        builder: (context, state) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _tabs(),
            Expanded(
              child: switch (state) {
                ApprovalCenterInitial() ||
                ApprovalCenterLoading() => const ApprovalListSkeleton(),
                ApprovalCenterFailure(:final failure) => ApprovalFailureView(
                  message: failure.message,
                  onRetry: () => _refresh(),
                ),
                ApprovalCenterLoaded()
                    when state.items.isEmpty && state.isRefreshing =>
                  const ApprovalListSkeleton(),
                ApprovalCenterLoaded()
                    when state.items.isEmpty && state.error != null =>
                  ApprovalFailureView(
                    message: state.error!,
                    onRetry: () => _refresh(),
                  ),
                ApprovalCenterLoaded() => _feed(state),
              },
            ),
          ],
        ),
      ),
    ),
  );
  Widget _tabs() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
    child: LayoutBuilder(
      builder: (_, box) {
        const labels = ['All', 'Pending', 'Approved', 'Declined'];
        final large = MediaQuery.textScalerOf(context).scale(12) > 18;
        Widget button(int i, double width) => SizedBox(
          width: width,
          child: FilledButton(
            onPressed: _actingId != null || _navigating
                ? null
                : () => _switchFilter(i),
            style: FilledButton.styleFrom(
              backgroundColor: _filter.index == i
                  ? Brand.primary
                  : const Color(0xFF242425),
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 44),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(
                  color: _filter.index == i
                      ? Colors.transparent
                      : const Color(0xFF363638),
                ),
              ),
              textStyle: approvalType(12),
            ),
            child: Text(labels[i], textAlign: TextAlign.center),
          ),
        );
        if (MediaQuery.sizeOf(context).height < 450) {
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < 4; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: button(i, large ? 142 : 100),
                  ),
              ],
            ),
          );
        }
        final columns = large || box.maxWidth < 310 ? 2 : 4,
            width = (box.maxWidth - (columns - 1) * 8) / columns;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [for (var i = 0; i < 4; i++) button(i, width)],
        );
      },
    ),
  );
  Widget _feed(ApprovalCenterLoaded state) => BondeRefreshable(
    onRefresh: _refresh,
    controller: _scroll,
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
    child: state.items.isEmpty
        ? EmptyState(
            icon: Icons.fact_check_outlined,
            title: _filter == ApprovalCenterFilter.all
                ? 'No approvals yet'
                : 'No ${_filter.name} requests',
            subtitle: 'Pull down to refresh your approval requests.',
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (state.isRefreshing)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    'Refreshing requests…',
                    style: approvalType(12, color: Brand.onSurfaceVariant),
                  ),
                ),
              if (state.error != null)
                TextButton(
                  onPressed: () => _refresh(),
                  child: Text('${state.error} Tap to retry.'),
                ),
              for (final section in _grouped(state.items).entries) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 12),
                  child: Text(
                    section.key,
                    style: approvalType(14, color: Brand.onSurfaceVariant),
                  ),
                ),
                for (final item in section.value) ...[
                  ApprovalCard(
                    key: ValueKey(item.id),
                    item: item,
                    isApproving: _actingId == item.id && _decision == true,
                    isDeclining: _actingId == item.id && _decision == false,
                    onTap: () => _openDetail(item),
                    onApprove: () => _handleDecision(item, approve: true),
                    onDecline: () => _handleDecision(item, approve: false),
                  ),
                  const SizedBox(height: 12),
                ],
              ],
              if (state.hasMore)
                const Padding(
                  padding: EdgeInsets.all(8),
                  child: BondeLoadMoreIndicator(),
                ),
            ],
          ),
  );
  static Map<String, List<ApprovalItem>> _grouped(List<ApprovalItem> items) {
    final rows = [...items]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final result = <String, List<ApprovalItem>>{};
    for (final item in rows) {
      result
          .putIfAbsent(DateHelpers.relative(item.createdAt), () => [])
          .add(item);
    }
    return result;
  }
}

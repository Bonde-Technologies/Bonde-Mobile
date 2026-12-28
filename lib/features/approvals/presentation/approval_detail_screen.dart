import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../core/di/di.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/services/logging_service.dart';
import '../../../core/services/ui_feedback_service.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/date_helpers.dart';
import '../../../core/widgets/bonde_refreshable.dart';
import '../../../core/widgets/bonde_snackbar.dart';
import '../approval_detail_cubit.dart';
import '../data/approval_item.dart';
import '../data/approvals_repository.dart';
import 'approval_action_owner.dart';
import 'widgets/approval_action_buttons.dart';
import 'widgets/approval_ai_recommendation_card.dart';
import 'widgets/approval_avatar.dart';
import 'widgets/approval_design.dart';
import 'widgets/approval_payment_details_card.dart';
import 'widgets/approval_skeletons.dart';
import 'widgets/approval_status_banner.dart';

class ApprovalDetailScreen extends StatefulWidget {
  const ApprovalDetailScreen({super.key, required this.approvalId, this.cubit});
  final String approvalId;
  final ApprovalDetailCubit? cubit;
  @override
  State<ApprovalDetailScreen> createState() => _ApprovalDetailScreenState();
}

class _ApprovalDetailScreenState extends State<ApprovalDetailScreen>
    with WidgetsBindingObserver {
  late ApprovalDetailCubit _cubit;
  late ApprovalSessionLease _lease;
  StreamSubscription<dynamic>? _sessionChanges;
  Timer? _expiry;
  bool _busy = false, _approve = false, _retired = false;
  @override
  void initState() {
    super.initState();
    _lease = ApprovalSessionLease(context);
    _cubit =
        widget.cubit ??
        ApprovalDetailCubit(
          getIt<ApprovalsRepository>(),
          getIt<LoggingService>(),
        );
    _cubit.isSessionActive = () => _lease.active;
    _sessionChanges = _lease.changes?.listen((_) {
      if (!_lease.active && mounted) setState(() => _retired = true);
    });
    unawaited(_cubit.load(widget.approvalId));
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _expiry?.cancel();
    _sessionChanges?.cancel();
    if (widget.cubit == null) unawaited(_cubit.close());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        mounted &&
        ModalRoute.of(context)?.isCurrent == true) {
      unawaited(_cubit.load(widget.approvalId));
    }
  }

  Future<void> _handleDecision({required bool approve}) async {
    if (_busy || !_lease.active) return;
    final state = _cubit.state;
    if (state is! ApprovalDetailLoaded ||
        state.item.status != ApprovalStatus.pending) {
      return;
    }
    final owner = ApprovalActionOwner(context);
    if (!owner.active) {
      owner.dispose();
      return;
    }
    setState(() {
      _busy = true;
      _approve = approve;
    });
    try {
      final item = state.item;
      final code = await confirmOwnedApprovalAction(
        context,
        owner,
        reason:
            '${approve ? 'Allow one matching merchant retry for' : 'Decline'} ${item.title}, ${item.amountDisplay}. Approval does not complete payment.',
      );
      if (!mounted || !owner.active || code == null) return;
      final ok = await withApprovalAction(
        owner,
        () => _cubit.decide(approve: approve, passcode: code),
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
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reviewRules(ApprovalItem item) async {
    if (_busy || !_lease.active || item.cardId == null) return;
    final owner = ApprovalActionOwner(context);
    if (!owner.active) {
      owner.dispose();
      return;
    }
    setState(() => _busy = true);
    try {
      final proceed = await owner.navigate<bool>(
        () => showModalBottomSheet<bool>(
          context: context,
          isScrollControlled: true,
          builder: (sheet) => Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(sheet).bottom,
            ),
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Review card rules',
                      style: approvalType(20, weight: FontWeight.w600),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Changes apply to the card rules. This request’s merchant and amount stay unchanged. Return here and refresh before deciding.',
                      style: approvalType(14, color: Brand.onSurfaceVariant),
                    ),
                    const SizedBox(height: 20),
                    ApprovalButton(
                      label: 'Continue to card rules',
                      primary: true,
                      pill: true,
                      onPressed: () => Navigator.pop(sheet, true),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => Navigator.pop(sheet, false),
                      child: const Text('Cancel'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      if (!mounted || !owner.active || proceed != true) return;
      await owner.navigate<Object?>(
        () => context.push(AppRoutes.editCardRules.withArg(item.cardId!)),
      );
      if (owner.active) await _cubit.load(widget.approvalId);
    } finally {
      owner.dispose();
      if (mounted) setState(() => _busy = false);
    }
  }

  void _schedule(ApprovalItem item) {
    _expiry?.cancel();
    final end = item.approvalExpiresAt;
    if (item.status == ApprovalStatus.approved &&
        end != null &&
        end.isAfter(DateTime.now())) {
      _expiry = Timer(end.difference(DateTime.now()), () {
        if (mounted && ModalRoute.of(context)?.isCurrent == true) {
          unawaited(_cubit.load(widget.approvalId));
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) => BlocProvider<ApprovalDetailCubit>.value(
    value: _cubit,
    child: BlocConsumer<ApprovalDetailCubit, ApprovalDetailState>(
      listener: (context, state) {
        if (state is ApprovalDetailLoaded) {
          _schedule(state.item);
          if (state.error != null &&
              ModalRoute.of(context)?.isCurrent == true) {
            getIt<UiFeedbackService>().showSnackBar(
              state.error!,
              type: FeedbackType.error,
            );
          }
        }
      },
      builder: (context, state) => ApprovalScaffold(
        title: state is ApprovalDetailLoaded
            ? state.item.screenTitle
            : 'Approval',
        body: _retired
            ? const SingleChildScrollView(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Your session changed. Reopen this approval from Approval Center.',
                ),
              )
            : switch (state) {
                ApprovalDetailInitial() ||
                ApprovalDetailLoading() => const ApprovalDetailSkeleton(),
                ApprovalDetailFailure(:final failure) => ApprovalFailureView(
                  message: failure.message,
                  onRetry: () => _cubit.load(widget.approvalId),
                ),
                ApprovalDetailLoaded(:final item) => _content(item),
              },
      ),
    ),
  );
  Widget _content(ApprovalItem item) => BondeRefreshable(
    onRefresh: () => _cubit.load(widget.approvalId),
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (item.status == ApprovalStatus.pending &&
            (item.kind == ApprovalKind.renewal || item.thresholdWarning)) ...[
          ApprovalStatusBanner(
            variant: item.thresholdWarning
                ? ApprovalBannerVariant.security
                : ApprovalBannerVariant.renewal,
            title: item.thresholdWarning
                ? 'Purchase approval required'
                : 'Upcoming Renewal',
            subtitle: item.thresholdWarning
                ? 'Review this request and verify with your transaction passcode.'
                : item.renewalText ?? 'Next billing date was not supplied.',
          ),
          const SizedBox(height: 12),
        ],
        _hero(item),
        const SizedBox(height: 12),
        if (item.kind == ApprovalKind.subscription &&
            item.recurringEstimate != null) ...[
          ApprovalStatusBanner(
            variant: ApprovalBannerVariant.renewal,
            title: 'Recurring cost estimate',
            subtitle:
                '${item.recurringEstimate!}. This estimate does not confirm a scheduled charge.',
          ),
          const SizedBox(height: 12),
        ],
        if (item.thresholdWarning) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1B1B1D),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Why does this purchase need approval?',
                  style: approvalType(
                    13,
                    color: Brand.bannerYellowIcon,
                    weight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                for (final factor in item.riskFactors)
                  Text(
                    factor,
                    style: approvalType(13, color: Brand.onSurfaceVariant),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        ApprovalAiRecommendationCard(
          recommendation: item.status == ApprovalStatus.pending
              ? '${item.aiRecommendation}\n\n${item.notes?.trim().isNotEmpty == true ? item.notes! : item.decisionSummary}'
              : item.decisionSummary,
        ),
        const SizedBox(height: 12),
        ApprovalPaymentDetailsCard(rows: _rows(item)),
        const SizedBox(height: 12),
        if (item.status == ApprovalStatus.pending) ...[
          Text(
            'Both decisions require your transaction passcode. Approval permits one matching merchant retry within five minutes and does not complete payment.',
            style: approvalType(12, color: Brand.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          ApprovalActionButtons(
            item: item,
            isApproving: _busy && _approve,
            isDeclining: _busy && !_approve,
            onApprove: () => _handleDecision(approve: true),
            onDecline: () => _handleDecision(approve: false),
            onModify: item.cardId == null ? null : () => _reviewRules(item),
          ),
          if (item.cardId == null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                'Card rules are unavailable because this request does not include a card reference.',
                style: approvalType(12, color: Brand.onSurfaceVariant),
              ),
            ),
        ] else ...[
          Text(
            item.status.name.toUpperCase(),
            textAlign: TextAlign.center,
            style: approvalType(
              14,
              color: item.status == ApprovalStatus.approved
                  ? Brand.success
                  : Brand.error,
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            item.decisionSummary,
            style: approvalType(13, color: Brand.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          ApprovalButton(
            label: 'Refresh status',
            onPressed: () => _cubit.load(widget.approvalId),
          ),
        ],
      ],
    ),
  );
  Widget _hero(ApprovalItem item) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: const Color(0xFF1B1B1D),
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: Colors.white.withValues(alpha: .08)),
    ),
    child: Column(
      children: [
        ApprovalAvatar(
          letter: item.avatarLetter,
          seed: item.avatarSeed,
          size: 40,
        ),
        const SizedBox(height: 12),
        Text(
          item.title,
          textAlign: TextAlign.center,
          style: approvalType(16, weight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        Text(
          item.subtitleText,
          textAlign: TextAlign.center,
          style: approvalType(12, color: Brand.onSurfaceVariant),
        ),
        const SizedBox(height: 12),
        Text(
          '${item.amountDisplay}${item.billingPeriod}',
          textAlign: TextAlign.center,
          style: approvalType(30, weight: FontWeight.w900),
        ),
        if (item.frequency == ApprovalFrequency.oneTime) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF29292B),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'ONE-TIME PURCHASE',
              style: approvalType(10, color: Brand.onSurfaceVariant),
            ),
          ),
        ],
      ],
    ),
  );
  List<ApprovalDetailRow> _rows(ApprovalItem item) => [
    (label: 'Card to charge', value: item.cardLabel ?? 'Not supplied'),
    (label: 'Transaction type', value: item.categoryLabel),
    if (item.kind == ApprovalKind.subscription &&
        item.nextOccurrenceDate != null)
      (
        label: 'Next billing date',
        value: DateHelpers.short(item.nextOccurrenceDate!),
      ),
    if (item.kind == ApprovalKind.renewal) ...[
      (label: 'Card created', value: item.activeSinceText ?? 'Not supplied'),
      (label: 'Total card spend', value: item.totalSpentText ?? 'Not supplied'),
    ],
    (label: 'Request amount', value: item.amountDisplay),
    if (item.approvalExpiresAt != null)
      (
        label: 'Recorded retry-window end',
        value: DateHelpers.full(item.approvalExpiresAt!),
      ),
  ];
}

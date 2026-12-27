import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_refreshable.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'package:bonde/core/widgets/bonde_screen_background.dart';
import 'package:bonde/core/widgets/bonde_snackbar.dart';
import 'package:bonde/core/widgets/bonde_status_chip.dart';
import 'package:bonde/core/widgets/error_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:bonde/features/finance/finance_confirmation.dart';
import '../approval_detail_cubit.dart';
import '../data/approval_item.dart';
import '../data/approvals_repository.dart';
import 'widgets/approval_action_buttons.dart';
import 'widgets/approval_avatar.dart';
import 'widgets/approval_payment_details_card.dart';
import 'widgets/approval_skeletons.dart';
import 'widgets/approval_status_banner.dart';

/// Approval Detail: the four flows (purchase / subscription / renewal /
/// security review) rendered from the transaction's real fields, with a
/// reusable banner, AI recommendation, payment details and the decision
/// controls. Decisions are optimistic; a failed `PATCH` reverts to the
/// pre-decision record and surfaces the error via snackbar.
class ApprovalDetailScreen extends StatefulWidget {
  const ApprovalDetailScreen({super.key, required this.approvalId, this.cubit});

  final String approvalId;
  final ApprovalDetailCubit? cubit;

  @override
  State<ApprovalDetailScreen> createState() => _ApprovalDetailScreenState();
}

class _ApprovalDetailScreenState extends State<ApprovalDetailScreen> {
  late final ApprovalDetailCubit _cubit;
  bool _isApproving = false;
  bool _isDeclining = false;

  @override
  void initState() {
    super.initState();
    _cubit =
        widget.cubit ??
        ApprovalDetailCubit(
          getIt<ApprovalsRepository>(),
          getIt<LoggingService>(),
        );
    _cubit.load(widget.approvalId);
  }

  Future<void> _handleDecision({required bool approve}) async {
    final passcode = await confirmFinance(context);
    if (!mounted || passcode == null) return;
    setState(() {
      if (approve) {
        _isApproving = true;
      } else {
        _isDeclining = true;
      }
    });
    final ok = await _cubit.decide(approve: approve, passcode: passcode);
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
      _isApproving = false;
      _isDeclining = false;
    });
  }

  @override
  Widget build(BuildContext context) => BlocProvider<ApprovalDetailCubit>.value(
    value: _cubit,
    child: BlocConsumer<ApprovalDetailCubit, ApprovalDetailState>(
      listener: (context, state) {
        if (state is ApprovalDetailLoaded && state.error != null) {
          getIt<UiFeedbackService>().showSnackBar(
            state.error!,
            type: FeedbackType.error,
          );
        }
      },
      builder: (context, state) {
        final item = switch (state) {
          ApprovalDetailLoaded(:final item) => item,
          _ => null,
        };

        return BondeScaffold(
          title: item?.screenTitle ?? 'Approval',
          centerTitle: true,
          background: const BondeBlurBackground(),
          body: switch (state) {
            ApprovalDetailInitial() ||
            ApprovalDetailLoading() => const ApprovalDetailSkeleton(),
            ApprovalDetailFailure(:final failure) => ErrorView(
              message: failure.message,
              onRetry: () => _cubit.load(widget.approvalId),
            ),
            ApprovalDetailLoaded(:final item) => _buildContent(item),
          },
        );
      },
    ),
  );

  Widget _buildContent(ApprovalItem item) => BondeRefreshable(
    onRefresh: () => _cubit.load(widget.approvalId),
    padding: EdgeInsets.fromLTRB(
      context.dsW(20),
      context.dsH(12),
      context.dsW(20),
      context.dsH(24),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (item.kind == ApprovalKind.renewal)
          ApprovalStatusBanner(
            variant: ApprovalBannerVariant.renewal,
            title: 'Upcoming Renewal',
            subtitle:
                item.renewalText ?? 'Your subscription renews automatically.',
          ),
        if (item.kind == ApprovalKind.securityReview)
          const ApprovalStatusBanner(
            variant: ApprovalBannerVariant.security,
            title: 'Purchase approval required',
            subtitle: 'Verification required for approval.',
          ),
        if (item.kind == ApprovalKind.renewal ||
            item.kind == ApprovalKind.securityReview)
          SizedBox(height: context.dsH(12)),
        _ApprovalDetailHeader(item),
        SizedBox(height: context.dsH(20)),
        if (item.recurringEstimate case final estimate?) ...<Widget>[
          _RecurringEstimateCard(estimate),
          SizedBox(height: context.dsH(12)),
        ],
        if (item.riskFactors.isNotEmpty) ...<Widget>[
          _RiskFactorsCard(item.riskFactors),
          SizedBox(height: context.dsH(12)),
        ],
        Text(
          item.notes ??
              'Approve to allow one matching merchant retry within five minutes.',
        ),
        SizedBox(height: context.dsH(12)),
        ApprovalPaymentDetailsCard(rows: _paymentRows(item)),
        SizedBox(height: context.dsH(20)),
        if (item.status == ApprovalStatus.pending)
          ApprovalActionButtons(
            item: item,
            isApproving: _isApproving,
            isDeclining: _isDeclining,
            onApprove: () => _handleDecision(approve: true),
            onDecline: () => _handleDecision(approve: false),
          )
        else
          _DecisionChip(item.status),
      ],
    ),
  );

  List<ApprovalDetailRow> _paymentRows(ApprovalItem item) {
    final rows = <ApprovalDetailRow>[
      (label: 'Card to charge', value: item.cardLabel ?? '—'),
      (label: 'Category', value: item.categoryLabel),
    ];
    if (item.kind != ApprovalKind.purchase) {
      rows.add((label: 'Billing cycle', value: item.billingTag));
    }
    if (item.kind == ApprovalKind.renewal) {
      rows.add((label: 'Active since', value: item.activeSinceText ?? '—'));
      rows.add((label: 'Total spent', value: item.totalSpentText ?? '—'));
    }
    rows.add((label: 'Amount due', value: item.amountDisplay));
    return rows;
  }
}

class _RecurringEstimateCard extends StatelessWidget {
  const _RecurringEstimateCard(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(context.dsW(14)),
    decoration: BoxDecoration(
      color: Brand.bannerOrangeFill,
      borderRadius: BorderRadius.circular(context.dsR(16)),
      border: Border.all(color: Brand.bannerOrangeBorder),
    ),
    child: Row(
      children: <Widget>[
        Container(
          width: context.dsR(40),
          height: context.dsR(40),
          decoration: BoxDecoration(
            color: Brand.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(context.dsR(12)),
          ),
          child: Icon(
            Icons.repeat_rounded,
            color: Brand.primary,
            size: context.dsW(20),
          ),
        ),
        SizedBox(width: context.dsW(12)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Recurring Charge Scheduled',
                style: TextStyle(
                  color: Brand.onSurface,
                  fontSize: context.dsSp(13),
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: context.dsH(3)),
              Text(
                text,
                style: TextStyle(
                  color: Brand.onSurfaceVariant,
                  fontSize: context.dsSp(12),
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Yellow-toned callout listing what looks unusual about a flagged
/// security-review transaction.
class _RiskFactorsCard extends StatelessWidget {
  const _RiskFactorsCard(this.factors);

  final List<String> factors;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(context.dsW(14)),
    decoration: BoxDecoration(
      color: Brand.bannerYellowFill,
      borderRadius: BorderRadius.circular(context.dsR(16)),
      border: Border.all(color: Brand.bannerYellowBorder),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Icon(
              Icons.shield_outlined,
              size: context.dsW(18),
              color: Brand.bannerYellowIcon,
            ),
            SizedBox(width: context.dsW(8)),
            Flexible(
              child: Text(
                'Why does this purchase need approval?',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Brand.bannerYellowIcon,
                  fontSize: context.dsSp(13),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: context.dsH(10)),
        for (final factor in factors)
          Padding(
            padding: EdgeInsets.only(top: context.dsH(6)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Padding(
                  padding: EdgeInsets.only(top: context.dsR(5)),
                  child: Icon(
                    Icons.circle,
                    size: context.dsR(5),
                    color: Brand.onSurfaceVariant,
                  ),
                ),
                SizedBox(width: context.dsW(8)),
                Expanded(
                  child: Text(
                    factor,
                    style: TextStyle(
                      color: Brand.onSurfaceVariant,
                      fontSize: context.dsSp(13),
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

/// Header of the approval detail screen: avatar, title, subtitle, amount and
/// billing tag.
class _ApprovalDetailHeader extends StatelessWidget {
  const _ApprovalDetailHeader(this.item);

  final ApprovalItem item;

  @override
  Widget build(BuildContext context) => Column(
    children: <Widget>[
      ApprovalAvatar(
        letter: item.avatarLetter,
        seed: item.avatarSeed,
        size: context.dsR(56),
      ),
      SizedBox(height: context.dsH(14)),
      Text(
        item.title,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Brand.onSurface,
          fontSize: context.dsSp(20),
          fontWeight: FontWeight.w700,
        ),
      ),
      SizedBox(height: context.dsH(4)),
      Text(
        item.subtitleText,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Brand.onSurfaceVariant,
          fontSize: context.dsSp(14),
        ),
      ),
      SizedBox(height: context.dsH(10)),
      Text.rich(
        TextSpan(
          text: item.amountDisplay,
          style: TextStyle(
            color: Brand.onSurface,
            fontSize: context.dsSp(30),
            fontWeight: FontWeight.w800,
          ),
          children: <InlineSpan>[
            if (item.billingPeriod.isNotEmpty)
              TextSpan(
                text: item.billingPeriod,
                style: TextStyle(
                  color: Brand.onSurfaceVariant,
                  fontSize: context.dsSp(16),
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
      ),
      SizedBox(height: context.dsH(10)),
      Container(
        padding: EdgeInsets.symmetric(
          horizontal: context.dsW(10),
          vertical: context.dsH(3),
        ),
        decoration: BoxDecoration(
          color: Brand.secondary.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(context.dsR(6)),
          border: Border.all(color: Brand.secondary.withValues(alpha: 0.4)),
        ),
        child: Text(
          item.billingTag,
          style: TextStyle(
            color: Brand.secondary,
            fontSize: context.dsSp(11),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    ],
  );
}

/// Read-only status chip shown once a decision has been recorded.
class _DecisionChip extends StatelessWidget {
  const _DecisionChip(this.status);

  final ApprovalStatus status;

  @override
  Widget build(BuildContext context) {
    final (String label, Color color) = switch (status) {
      ApprovalStatus.pending => ('PENDING', Brand.secondary),
      ApprovalStatus.approved => ('APPROVED', Brand.success),
      ApprovalStatus.declined => ('DECLINED', Brand.error),
    };

    return Center(
      child: BondeStatusChip(label: label, color: color),
    );
  }
}

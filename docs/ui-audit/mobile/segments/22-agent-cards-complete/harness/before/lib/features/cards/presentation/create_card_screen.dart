import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_back_button.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'package:bonde/core/widgets/bonde_snackbar.dart';
import 'package:bonde/core/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:bonde/features/finance/finance_confirmation.dart';
import 'package:bonde/features/finance/finance_handoff_owner.dart';
import 'package:bonde/features/finance/finance_repository.dart';
import 'package:bonde/features/finance/finance_setup_screen.dart';
import '../cards_list_cubit.dart';
import '../create_card_cubit.dart';
import '../data/cards_repository.dart';
import 'widgets/card_capacity_sheet.dart';
import 'widgets/create_card_details_step.dart';
import 'widgets/create_card_review_step.dart';
import 'widgets/create_card_rules_step.dart';

/// The three-step create-card wizard: pick a type (1), set the name + rules
/// (2), review (3). The CTA lives on the scaffold so it stays pinned above the
/// keyboard while the form scrolls.
///
/// On success the screen shows the confirmation snackbar then pops with
/// `true`; the callers (cards list, dashboard) refresh on that return.
///
/// The cubit is created per screen (the flow state is screen-bound); tests
/// supply their own via [cubit].
class CreateCardScreen extends StatefulWidget {
  const CreateCardScreen({super.key, this.cubit});

  final CreateCardCubit? cubit;

  @override
  State<CreateCardScreen> createState() => _CreateCardScreenState();
}

class _CreateCardScreenState extends State<CreateCardScreen> {
  late final CreateCardCubit _cubit;
  bool _noticeOpen = false;
  FinanceHandoffOwner? _bankingIntent;
  bool _handoffBusy = false;
  bool _handoffPaused = false;

  @override
  void initState() {
    super.initState();
    _cubit =
        widget.cubit ??
        CreateCardCubit(getIt<CardsRepository>(), getIt<LoggingService>());
    _cubit.checkAccess();
  }

  @override
  void dispose() {
    _bankingIntent?.dispose();
    if (widget.cubit == null) _cubit.close();
    super.dispose();
  }

  Future<void> _showLimit() async {
    if (_noticeOpen || _cubit.state.access == null) return;
    _noticeOpen = true;
    final result = await showCardCapacitySheet(context, _cubit.state.access!);
    _noticeOpen = false;
    if (!mounted) return;
    switch (result) {
      case CardCapacityAction.cards:
        context.go(AppRoutes.cards);
        if (getIt.isRegistered<CardsListCubit>()) {
          await getIt<CardsListCubit>().showAll();
        }
      case CardCapacityAction.history:
        await context.push(AppRoutes.cardHistoryOverview);
      case CardCapacityAction.premium:
        await context.push(AppRoutes.cardPlan);
        if (mounted) await _cubit.checkAccess();
      case null:
        break;
    }
  }

  void _handleBack(CreateCardStep step) {
    if (step == CreateCardStep.details) {
      Navigator.of(context).maybePop();
      return;
    }
    _cubit.previous();
  }

  Future<void> _submit() async {
    if (_handoffBusy) return;
    _bankingIntent?.dispose();
    final owner = _bankingIntent = FinanceHandoffOwner(
      context,
      onRetired: () {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => _handoffPaused = true);
        });
        WidgetsBinding.instance.scheduleFrame();
      },
    );
    if (!owner.active) {
      owner.dispose();
      return;
    }
    _cubit.bindHandoff(() => owner.active);
    setState(() => _handoffBusy = true);
    try {
      if (!await _cubit.checkAccess() || !owner.active) return;
      final access = _cubit.state.access;
      if (access?.customerReady != true) {
        await owner.navigate<void>(
          () => Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (_) => FinanceSetupScreen(onAbandoned: owner.retire),
            ),
          ),
        );
        if (!mounted || !owner.active) return;
        if (!await _cubit.checkAccess()) return;
        if (!mounted ||
            !owner.active ||
            _cubit.state.access?.customerReady != true) {
          return;
        }
      }
      if (_cubit.state.access?.configured != true) {
        getIt<UiFeedbackService>().showSnackBar(
          'Card issuance is currently unavailable.',
          type: FeedbackType.error,
        );
        return;
      }
      final quotedFee = _cubit.state.issueFee;
      final passcode = await owner.navigate<String>(
        () => confirmFinance(
          context,
          reason:
              'Create an NGN ${_cubit.state.brand ?? 'virtual'} card. Issuance fee: $quotedFee NGN. You can allocate spending funds after issuance.',
        ),
      );
      if (!mounted || !owner.active || passcode == null) return;
      _cubit.bindHandoff(() => owner.active);
      final bool created = await withFinanceHandoff(
        FinanceRequestScope(
          cancel: owner.cancel,
          isActive: () => owner.active,
          owner: owner.account!,
        ),
        () => _cubit.submit(passcode: passcode, quotedFee: quotedFee),
      );
      if (!mounted || !owner.active || !created) return;
      getIt<UiFeedbackService>().showSnackBar(
        'Card request submitted. Refresh to check its status.',
        type: FeedbackType.success,
      );
      if (mounted && Navigator.of(context).canPop()) {
        context.pop(true);
      }
    } finally {
      _cubit.bindHandoff(null);
      owner.dispose();
      if (mounted) setState(() => _handoffBusy = false);
    }
  }

  Future<void> _handleCta(CreateCardStep step) async {
    if (step != CreateCardStep.review && !await _cubit.checkAccess()) return;
    if (!mounted) return;
    switch (step) {
      case CreateCardStep.details || CreateCardStep.rules:
        _cubit.next();
      case CreateCardStep.review:
        await _submit();
    }
  }

  @override
  Widget build(BuildContext context) => _handoffPaused
      ? BondeScaffold(
          title: 'Create new card',
          body: Column(
            children: [
              const Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'Card setup paused. Check Banking & activity before starting a new request.',
                ),
              ),
              TextButton(
                onPressed: () {
                  final router = GoRouter.maybeOf(context);
                  if (router != null) {
                    router.go(AppRoutes.cards);
                  } else {
                    Navigator.of(context).maybePop();
                  }
                },
                child: const Text('Back to cards'),
              ),
            ],
          ),
        )
      : BlocProvider<CreateCardCubit>.value(
          value: _cubit,
          child: BlocConsumer<CreateCardCubit, CreateCardState>(
            listener: (context, state) {
              if (!state.checkingAccess && state.creationBlocked) {
                _showLimit();
              }
              if (state.error case final String message?) {
                getIt<UiFeedbackService>().showSnackBar(
                  message,
                  type: FeedbackType.error,
                );
              }
            },
            builder: (context, state) => BondeScaffold(
              title: 'Create new card',
              leading: Center(
                child: BondeBackButton(
                  onPressed: () => _handleBack(state.step),
                ),
              ),
              bottomNavigationBar: SafeArea(
                top: false,
                minimum: EdgeInsets.fromLTRB(
                  context.dsW(20),
                  context.dsH(12),
                  context.dsW(20),
                  context.dsH(12),
                ),
                child: BondeButton.primary(
                  label: switch (state.step) {
                    CreateCardStep.details => 'Continue',
                    CreateCardStep.rules => 'Continue',
                    CreateCardStep.review => 'Create Card',
                  },
                  isLoading: state.isSubmitting || _handoffBusy,
                  onPressed: state.isSubmitting || state.checkingAccess
                      ? null
                      : () => _handleCta(state.step),
                ),
              ),
              body: state.checkingAccess && state.access == null
                  ? Padding(
                      padding: EdgeInsets.all(context.dsW(20)),
                      child: Column(
                        children: [
                          SkeletonBox(height: context.dsH(24)),
                          SizedBox(height: context.dsH(24)),
                          const SkeletonListRow(),
                          const SkeletonListRow(),
                          const SkeletonListRow(),
                        ],
                      ),
                    )
                  : Column(
                      children: <Widget>[
                        _StepHeader(step: state.step),
                        Expanded(
                          child: switch (state.step) {
                            CreateCardStep.details => CreateCardDetailsStep(
                              state: state,
                              cubit: _cubit,
                            ),
                            CreateCardStep.rules => CreateCardRulesStep(
                              state: state,
                              cubit: _cubit,
                            ),
                            CreateCardStep.review => CreateCardReviewStep(
                              state: state,
                              onEdit: _cubit.goTo,
                            ),
                          },
                        ),
                      ],
                    ),
            ),
          ),
        );
}

/// `STEP n OF 3` + caption + three-segment progress bar fixed above the body.
class _StepHeader extends StatelessWidget {
  const _StepHeader({required this.step});

  final CreateCardStep step;

  int get _index => switch (step) {
    CreateCardStep.details => 1,
    CreateCardStep.rules => 2,
    CreateCardStep.review => 3,
  };

  String get _caption => switch (step) {
    CreateCardStep.details => 'Choose Card Type',
    CreateCardStep.rules => 'Set your rules',
    CreateCardStep.review => 'Review Details',
  };

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      context.dsW(20),
      context.dsH(4),
      context.dsW(20),
      context.dsH(4),
    ),
    child: Column(
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text(
              'STEP $_index OF 3',
              style: TextStyle(
                color: Brand.primary,
                fontSize: context.dsSp(12),
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
            Text(
              _caption,
              style: TextStyle(
                color: Brand.onSurfaceVariant,
                fontSize: context.dsSp(12),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        SizedBox(height: context.dsH(8)),
        Row(
          children: <Widget>[
            _segment(context, active: true),
            SizedBox(width: context.dsW(4)),
            _segment(context, active: _index >= 2),
            SizedBox(width: context.dsW(4)),
            _segment(context, active: _index >= 3),
          ],
        ),
      ],
    ),
  );

  Widget _segment(BuildContext context, {required bool active}) => Expanded(
    child: Container(
      height: context.dsH(3),
      decoration: BoxDecoration(
        color: active ? Brand.primary : Brand.outline,
        borderRadius: BorderRadius.circular(context.dsR(2)),
      ),
    ),
  );
}

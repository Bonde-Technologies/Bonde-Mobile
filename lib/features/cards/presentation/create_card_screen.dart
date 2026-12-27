import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_back_button.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:bonde/core/widgets/bonde_snackbar.dart';
import 'package:bonde/core/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../finance/finance_repository.dart';
import '../../finance/finance_setup_screen.dart';
import '../create_card_cubit.dart';
import '../data/cards_repository.dart';
import 'cards_action_owner.dart';
import 'widgets/card_capacity_sheet.dart';
import 'widgets/cards_design.dart';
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
  CardsActionOwner? _bankingIntent;
  bool _handoffBusy = false;
  bool _handoffPaused = false;
  bool _stepBusy = false;
  late final CardsSessionLease _lease;

  @override
  void initState() {
    super.initState();
    _cubit =
        widget.cubit ??
        CreateCardCubit(getIt<CardsRepository>(), getIt<LoggingService>());
    _lease = CardsSessionLease(context);
    _cubit.bindHandoff(() => _lease.active);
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
    final owner = CardsActionOwner(context);
    if (!owner.active) {
      owner.dispose();
      return;
    }
    _noticeOpen = true;
    try {
      final result = await owner.navigate<CardCapacityAction>(
        () => showCardCapacitySheet(context, _cubit.state.access!),
      );
      if (!mounted || !owner.active) return;
      switch (result) {
        case CardCapacityAction.cards:
          context.go(AppRoutes.cards);
        case CardCapacityAction.history:
          await owner.navigate<Object?>(
            () => context.push(AppRoutes.cardHistoryOverview),
          );
        case CardCapacityAction.premium:
          await owner.navigate<Object?>(() => context.push(AppRoutes.cardPlan));
          if (owner.active) await _cubit.checkAccess();
        case null:
          break;
      }
    } finally {
      _noticeOpen = false;
      owner.dispose();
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
    final owner = _bankingIntent = CardsActionOwner(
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
        () => confirmOwnedCardAction(
          context,
          owner,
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
      _cubit.bindHandoff(() => _lease.active);
      owner.dispose();
      if (mounted) setState(() => _handoffBusy = false);
    }
  }

  Future<void> _handleCta(CreateCardStep step) async {
    if (_stepBusy || _handoffBusy) return;
    if (step == CreateCardStep.review) {
      await _submit();
      return;
    }
    final owner = CardsActionOwner(context);
    if (!owner.active) {
      owner.dispose();
      return;
    }
    _stepBusy = true;
    _cubit.bindHandoff(() => owner.active);
    try {
      if (!await _cubit.checkAccess() || !owner.active) return;
      if (_cubit.state.step == step) _cubit.next();
    } finally {
      _cubit.bindHandoff(() => _lease.active);
      owner.dispose();
      _stepBusy = false;
    }
  }

  @override
  Widget build(BuildContext context) => _handoffPaused
      ? CardsScaffold(
          title: 'Create Card',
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
            builder: (context, state) => CardsScaffold(
              title: 'Create Card',
              leading: Center(
                child: BondeBackButton(
                  onPressed: () => _handleBack(state.step),
                ),
              ),
              bottomNavigationBar: Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.viewInsetsOf(context).bottom,
                ),
                child: SafeArea(
                  top: false,
                  minimum: EdgeInsets.fromLTRB(
                    16.0,
                    context.dsH(12),
                    16.0,
                    context.dsH(12),
                  ),
                  child: BondeButton.primary(
                    borderRadius: 28,
                    showProcessing: false,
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
              ),
              body: state.checkingAccess && state.access == null
                  ? SingleChildScrollView(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          children: [
                            SkeletonBox(height: context.dsH(24)),
                            SizedBox(height: context.dsH(24)),
                            const SkeletonListRow(),
                            const SkeletonListRow(),
                            const SkeletonListRow(),
                          ],
                        ),
                      ),
                    )
                  : LayoutBuilder(
                      builder: (context, box) => Column(
                        children: <Widget>[
                          if (box.maxHeight > 100)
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
    padding: EdgeInsets.fromLTRB(16.0, context.dsH(4), 16.0, context.dsH(4)),
    child: Column(
      children: <Widget>[
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 12,
          runSpacing: 4,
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

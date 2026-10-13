import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'package:bonde/core/widgets/bonde_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../create_card_cubit.dart';
import '../data/cards_repository.dart';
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

  @override
  void initState() {
    super.initState();
    _cubit =
        widget.cubit ??
        CreateCardCubit(getIt<CardsRepository>(), getIt<LoggingService>());
  }

  void _handleBack(CreateCardStep step) {
    if (step == CreateCardStep.details) {
      Navigator.of(context).maybePop();
      return;
    }
    _cubit.previous();
  }

  Future<void> _submit() async {
    final bool created = await _cubit.submit();
    if (!mounted || !created) return;
    getIt<UiFeedbackService>().showSnackBar(
      'Card created.',
      type: FeedbackType.success,
    );
    if (mounted && Navigator.of(context).canPop()) {
      context.pop(true);
    }
  }

  void _handleCta(CreateCardStep step) {
    switch (step) {
      case CreateCardStep.details || CreateCardStep.rules:
        _cubit.next();
      case CreateCardStep.review:
        _submit();
    }
  }

  @override
  Widget build(BuildContext context) => BlocProvider<CreateCardCubit>.value(
    value: _cubit,
    child: BlocConsumer<CreateCardCubit, CreateCardState>(
      listener: (context, state) {
        if (state.error case final String message?) {
          getIt<UiFeedbackService>().showSnackBar(
            message,
            type: FeedbackType.error,
          );
        }
      },
      builder: (context, state) => BondeScaffold(
        title: 'Create new card',
        leading: _BackButton(onPressed: () => _handleBack(state.step)),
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
            isLoading: state.isSubmitting,
            onPressed: state.isSubmitting ? null : () => _handleCta(state.step),
          ),
        ),
        body: Column(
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

/// Mock's 40×40 rounded back button in place of the default app-bar arrow.
class _BackButton extends StatelessWidget {
  const _BackButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Center(
    child: SizedBox(
      width: context.dsW(40),
      height: context.dsW(40),
      child: Material(
        color: Brand.surfaceContainer,
        borderRadius: BorderRadius.circular(context.dsR(12)),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(context.dsR(12)),
          child: Icon(
            Icons.arrow_back_ios_new,
            color: Brand.onSurface,
            size: context.dsW(16),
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

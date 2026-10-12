import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'package:bonde/core/widgets/bonde_screen_background.dart';
import 'package:bonde/core/widgets/bonde_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../create_card_cubit.dart';
import '../data/cards_repository.dart';
import 'widgets/create_card_details_step.dart';
import 'widgets/create_card_review_step.dart';
import 'widgets/create_card_rules_step.dart';

/// The three-step create-card wizard: type + name (1), per-type rules (2),
/// review (3). The CTA lives on the scaffold so it stays pinned above the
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
  late final TextEditingController _nicknameController;
  late final TextEditingController _maxSpendController;

  @override
  void initState() {
    super.initState();
    final CreateCardState initial =
        widget.cubit?.state ?? const CreateCardState();
    _cubit =
        widget.cubit ??
        CreateCardCubit(getIt<CardsRepository>(), getIt<LoggingService>());
    _nicknameController = TextEditingController(text: initial.nickname);
    _maxSpendController = TextEditingController(text: initial.maxSpendLimit);
  }

  @override
  void dispose() {
    _nicknameController.dispose();
    _maxSpendController.dispose();
    super.dispose();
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
      Navigator.of(context).pop(true);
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
    child: BlocBuilder<CreateCardCubit, CreateCardState>(
      builder: (context, state) => BondeScaffold(
        title: 'Create card',
        centerTitle: true,
        background: const BondeBlurBackground(),
        leading: BackButton(onPressed: () => _handleBack(state.step)),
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
              CreateCardStep.review => 'Create card',
            },
            isLoading: state.isSubmitting,
            onPressed: state.isSubmitting
                ? null
                : () => _handleCta(state.step),
          ),
        ),
        body: switch (state.step) {
          CreateCardStep.details => CreateCardDetailsStep(
            state: state,
            cubit: _cubit,
            nicknameController: _nicknameController,
            maxSpendController: _maxSpendController,
          ),
          CreateCardStep.rules => CreateCardRulesStep(
            state: state,
            cubit: _cubit,
          ),
          CreateCardStep.review => CreateCardReviewStep(state: state),
        },
      ),
    ),
  );
}
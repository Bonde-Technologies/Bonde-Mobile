import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:bonde/core/widgets/bonde_page_skeleton.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'package:bonde/core/widgets/bonde_snackbar.dart';
import 'package:bonde/core/widgets/error_view.dart';
import 'package:bonde/features/finance/finance_confirmation.dart';
import '../create_card_cubit.dart';
import '../data/card_models.dart';
import '../data/cards_repository.dart';
import '../edit_card_rules_cubit.dart';
import 'widgets/create_card_rules_step.dart';

class EditCardRulesScreen extends StatefulWidget {
  const EditCardRulesScreen({
    super.key,
    required this.cardId,
    this.repository,
    this.log,
  });
  final String cardId;
  final CardsRepository? repository;
  final LoggingService? log;

  @override
  State<EditCardRulesScreen> createState() => _EditCardRulesScreenState();
}

class _EditCardRulesScreenState extends State<EditCardRulesScreen> {
  EditCardRulesCubit? _cubit;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _cubit?.close();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    final repository = widget.repository ?? getIt<CardsRepository>();
    try {
      final results = await Future.wait<Object>([
        repository.get(widget.cardId),
        repository.locks(widget.cardId),
        repository.merchants(widget.cardId),
        repository.categories(widget.cardId),
      ]);
      if (!mounted) return;
      final card = results[0] as CardDto;
      if (card.status == CardStatus.cancelled ||
          card.isRetired ||
          card.isExpired) {
        throw const ApiFailure(
          kind: FailureKind.business,
          message: 'Destroyed cards cannot be edited.',
        );
      }
      setState(
        () => _cubit = EditCardRulesCubit(
          repository,
          widget.log ?? getIt<LoggingService>(),
          card: card,
          locks: results[1] as List<CardLockDto>,
          merchants: results[2] as List<CardMerchantDto>,
          categories: results[3] as List<CardCategoryDto>,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _error = error is ApiFailure
            ? error.message
            : 'Could not load card rules. Please try again.',
      );
    }
  }

  Future<void> _save() async {
    final passcode = await confirmFinance(context);
    if (!mounted || passcode == null) return;
    final saved = await _cubit!.submit(passcode: passcode);
    if (!saved || !mounted) return;
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    getIt<UiFeedbackService>().showSnackBar(
      'Card rules updated.',
      type: FeedbackType.success,
    );
    context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = _cubit;
    if (cubit == null) {
      return BondeScaffold(
        title: 'Edit Rules',
        centerTitle: true,
        body: _error == null
            ? const BondePageSkeleton()
            : ErrorView(message: _error!, onRetry: _load),
      );
    }
    return BlocConsumer<EditCardRulesCubit, CreateCardState>(
      bloc: cubit,
      listener: (_, state) {
        if (state.error case final error?) {
          getIt<UiFeedbackService>().showSnackBar(
            error,
            type: FeedbackType.error,
          );
        }
      },
      builder: (context, state) => PopScope(
        canPop: !state.isSubmitting,
        child: BondeScaffold(
          title: 'Edit Rules',
          centerTitle: true,
          body: AbsorbPointer(
            absorbing: state.isSubmitting,
            child: CreateCardRulesStep(state: state, cubit: cubit),
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            minimum: EdgeInsets.all(context.dsW(20)),
            child: BondeButton.primary(
              label: 'Save',
              onPressed: _save,
              isLoading: state.isSubmitting,
            ),
          ),
        ),
      ),
    );
  }
}

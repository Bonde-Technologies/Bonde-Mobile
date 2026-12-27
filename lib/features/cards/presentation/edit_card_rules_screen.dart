import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/di.dart';
import '../../../core/errors/api_failure.dart';
import '../../../core/services/logging_service.dart';
import '../../../core/services/ui_feedback_service.dart';
import '../../../core/widgets/bonde_button.dart';
import '../../../core/widgets/bonde_page_skeleton.dart';
import '../../../core/widgets/bonde_snackbar.dart';
import '../create_card_cubit.dart';
import '../data/card_models.dart';
import '../data/cards_repository.dart';
import '../edit_card_rules_cubit.dart';
import 'cards_action_owner.dart';
import 'widgets/cards_design.dart';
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
  bool _saving = false;
  int _generation = 0;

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
    final lease = CardsSessionLease(context);
    final generation = ++_generation;
    setState(() => _error = null);
    final repository = widget.repository ?? getIt<CardsRepository>();
    try {
      final results = await Future.wait<Object>([
        repository.get(widget.cardId),
        repository.locks(widget.cardId),
        repository.merchants(widget.cardId),
        repository.categories(widget.cardId),
      ]);
      if (!lease.active || generation != _generation) return;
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
      if (!lease.active || generation != _generation) return;
      setState(
        () => _error = error is ApiFailure
            ? error.message
            : 'Could not load card rules. Please try again.',
      );
    }
  }

  Future<void> _save() async {
    final cubit = _cubit;
    if (_saving || cubit == null || cubit.state.isSubmitting) return;
    final owner = CardsActionOwner(context);
    if (!owner.active) {
      owner.dispose();
      return;
    }
    setState(() => _saving = true);
    try {
      final code = await confirmOwnedCardAction(context, owner);
      if (!mounted || !owner.active || code == null) return;
      final saved = await withCardAction(
        owner,
        () => cubit.submit(passcode: code),
      );
      if (!mounted || !owner.active || !saved) return;
      getIt<UiFeedbackService>().showSnackBar(
        'Card rules updated.',
        type: FeedbackType.success,
      );
      context.pop(true);
    } finally {
      owner.dispose();
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = _cubit;
    if (cubit == null) {
      return CardsScaffold(
        title: 'Edit Rules',
        centerTitle: true,
        body: _error == null
            ? const BondePageSkeleton()
            : CardsFailureView(message: _error!, onRetry: _load),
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
        canPop: !state.isSubmitting && !_saving,
        child: CardsScaffold(
          title: 'Edit Rules',
          centerTitle: true,
          body: AbsorbPointer(
            absorbing: state.isSubmitting || _saving,
            child: CreateCardRulesStep(
              state: state,
              cubit: cubit,
              editing: true,
            ),
          ),
          bottomNavigationBar: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: SafeArea(
              top: false,
              minimum: const EdgeInsets.all(16.0),
              child: BondeButton.primary(
                borderRadius: 28,
                showProcessing: false,
                label: 'Save',
                onPressed: _saving ? null : _save,
                isLoading: state.isSubmitting || _saving,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

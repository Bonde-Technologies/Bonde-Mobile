import '../../core/errors/api_failure.dart';
import '../../core/services/logging_service.dart';
import 'create_card_cubit.dart';
import 'data/card_models.dart';
import 'data/cards_repository.dart';
import 'data/create_card_models.dart';

/// Uses the creation form controls, but only updates an existing card.
class EditCardRulesCubit extends CreateCardCubit {
  EditCardRulesCubit(
    this.repository,
    this.log, {
    required this.card,
    required this.locks,
    required this.merchants,
    required List<CardCategoryDto> categories,
  }) : super(
         repository,
         log,
         initialState: _initial(card, locks, merchants, categories),
       );

  final CardsRepository repository;
  final LoggingService log;
  final CardDto card;
  final List<CardLockDto> locks;
  final List<CardMerchantDto> merchants;

  static CreateCardState _initial(
    CardDto card,
    List<CardLockDto> locks,
    List<CardMerchantDto> merchants,
    List<CardCategoryDto> categories,
  ) {
    final variant = cardVariantFromLocks(locks);
    final config = <String, dynamic>{
      for (final lock in locks.where((lock) => lock.isActive)) ...lock.config,
    };
    final usageLimit = int.tryParse('${config['usageLimit'] ?? 1}') ?? 1;
    DateTime? date(String key) =>
        DateTime.tryParse('${config[key] ?? ''}')?.toLocal();
    return CreateCardState(
      step: CreateCardStep.rules,
      variant: variant,
      nickname: card.nickname ?? '',
      maxSpendLimit: card.maxSpendLimit ?? '',
      monthlyLimit: card.monthlyLimit ?? '${config['monthlyLimit'] ?? ''}',
      usageLimit: usageLimit,
      usageLimitType: usageLimit > 1
          ? UsageLimitType.multiUse
          : UsageLimitType.singleUse,
      start: date('start'),
      end: date('end'),
      merchants: merchants
          .map((merchant) => merchant.merchantCode ?? 'identity:${merchant.id}')
          .toList(),
      merchantLabels: {
        for (final merchant in merchants)
          merchant.merchantCode ?? 'identity:${merchant.id}':
              merchant.merchantName,
      },
      pendingMerchantLabel: config['pendingMerchantLabel'] as String? ?? '',
      categories: categories
          .where((category) => category.isAllowed)
          .map((category) => category.category)
          .toSet(),
      allowTopUp: card.allowTopUp,
      notifyHalfSpent: card.notifyHalfSpent,
      notifyLowBalance: card.notifyLowBalance,
      notifyBudgetReached: card.notifyBudgetReached,
    );
  }

  @override
  Future<bool> submit({required String passcode, String? quotedFee}) async {
    if (state.isSubmitting) return false;
    if (card.status == CardStatus.cancelled || card.isRetired) {
      emit(state.copyWith(error: 'Destroyed cards cannot be edited.'));
      return false;
    }
    final error = formError;
    if (error != null) {
      emit(state.copyWith(error: error));
      return false;
    }
    final changes = Map<String, dynamic>.of(cardRequest.toJson())
      ..removeWhere((_, value) => value == null);
    if (state.variant != CardVariant.standard) {
      final request = lockRequest;
      final lock = locks.firstWhere(
        (lock) => lock.isActive && lock.lockType == request.lockType,
      );
      changes['lock'] = {'id': lock.id, 'config': request.config};
    }
    if (state.variant == CardVariant.merchantLocked) {
      changes['merchants'] = state.merchants;
      if (state.pendingMerchantLabel.isNotEmpty) {
        changes['pendingMerchantLabel'] = state.pendingMerchantLabel;
      }
    }
    if (state.variant == CardVariant.categoryLocked) {
      changes['categories'] = state.categories
          .map(
            (category) =>
                AddCategoryRequest(category: category).toJson()['category'],
          )
          .toList();
    }
    emit(state.copyWith(isSubmitting: true, clearError: true));
    try {
      await repository.updateRules(
        card.id,
        changes,
        passcode: passcode,
        rulesVersion: card.rulesVersion,
      );
      if (isClosed) return false;
      emit(state.copyWith(isSubmitting: false));
      return true;
    } catch (error, stackTrace) {
      log.error('[cards] edit rules failed', error, stackTrace);
      if (!isClosed) {
        emit(
          state.copyWith(
            isSubmitting: false,
            error: error is ApiFailure
                ? error.message
                : 'Could not save card rules. Please try again.',
          ),
        );
      }
      return false;
    }
  }
}

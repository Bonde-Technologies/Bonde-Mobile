import 'dart:async';

import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/features/cards/create_card_cubit.dart';
import 'package:bonde/features/cards/data/card_access.dart';
import 'package:bonde/features/cards/data/card_models.dart';
import 'package:bonde/features/cards/data/cards_repository.dart';
import 'package:bonde/features/cards/data/create_card_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'cards_samples.dart';

class _MockRepo extends Mock implements CardsRepository {}

class _MockLog extends Mock implements LoggingService {}

void main() {
  late _MockRepo repo;
  late _MockLog log;
  late CreateCardCubit cubit;

  setUpAll(() {
    registerFallbackValue(const CreateCardRequest());
    registerFallbackValue(AddLockRequest.selfDestruct(1));
    registerFallbackValue(const AddMerchantRequest(merchantName: ''));
    registerFallbackValue(
      const AddCategoryRequest(category: CardRestrictedCategory.groceries),
    );
  });

  setUp(() {
    repo = _MockRepo();
    when(repo.creationAccess).thenAnswer((_) async => sampleCreationAccess);
    log = _MockLog();
    when(() => log.error(any(), any(), any())).thenReturn(null);
    cubit = CreateCardCubit(repo, log);
    addTearDown(cubit.close);
  });

  void setValidRules() {
    if (cubit.state.requiresMaxSpendLimit) cubit.setMaxSpendLimit('10000');
    switch (cubit.state.variant) {
      case CardVariant.timeLocked:
        cubit.setStart(DateTime.utc(2026, 10, 1));
        cubit.setEnd(DateTime.utc(2026, 10, 31));
      case CardVariant.merchantLocked:
        cubit.addMerchant('Jumia');
      case CardVariant.categoryLocked:
        cubit.toggleCategory(CardRestrictedCategory.groceries);
      case CardVariant.budgetLocked:
        cubit.setMonthlyLimit('7000');
      case CardVariant.standard || CardVariant.selfDestruct:
        break;
    }
  }

  /// Advances details → rules → review for a variant whose rules step needs no
  /// configuration, or the default (self-destruct).
  bool toReview({String nickname = 'Weekend'}) {
    cubit.setNickname(nickname);
    if (cubit.state.requiresMaxSpendLimit &&
        cubit.state.maxSpendLimit.isEmpty) {
      cubit.setMaxSpendLimit('10000');
    }
    if (!cubit.next()) return false;
    if (!cubit.next()) return false;
    return cubit.state.step == CreateCardStep.review;
  }

  test('blocks creation at capacity without changing existing cards', () async {
    when(repo.creationAccess).thenAnswer(
      (_) async => const CardCreationAccess(
        plan: 'FREE',
        standardActive: 1,
        ruleBasedActive: 2,
        standardLimit: 1,
        ruleBasedLimit: 2,
        canCreateStandard: false,
        canCreateRuleBased: false,
      ),
    );
    toReview();
    expect(await cubit.submit(), false);
    expect(cubit.state.creationBlocked, true);
    verifyNever(() => repo.createCard(any()));
    verifyNever(() => repo.cancel(any()));
    verifyNever(() => repo.delete(any()));
  });

  test('a failed capacity check never submits a card', () async {
    when(repo.creationAccess).thenThrow(
      const ApiFailure(kind: FailureKind.network, message: 'offline'),
    );
    toReview();
    expect(await cubit.submit(), false);
    expect(cubit.state.error, 'offline');
    verifyNever(() => repo.createCard(any()));
  });

  group('step navigation', () {
    test(
      'a nickname lets the wizard advance details → rules → review and back',
      () {
        expect(cubit.state.step, CreateCardStep.details);
        expect(toReview(), isTrue);
        expect(cubit.state.step, CreateCardStep.review);

        cubit.previous();
        expect(cubit.state.step, CreateCardStep.rules);
        cubit.previous();
        expect(cubit.state.step, CreateCardStep.details);
      },
    );

    test('standard cards keep the three steps — rules is informational', () {
      cubit.selectVariant(CardVariant.standard);
      expect(toReview(), isTrue);
      expect(cubit.state.step, CreateCardStep.review);
    });

    test('a blank nickname uses the selected card type name', () {
      expect(cubit.next(), isTrue);
      expect(cubit.state.step, CreateCardStep.rules);
      cubit.setMaxSpendLimit('10000');
      expect(cubit.next(), isTrue);
      expect(cubit.state.step, CreateCardStep.review);
      expect(cubit.state.resolvedNickname, 'Self-Destruct Card');
    });

    test('previous() does nothing on the first step', () {
      cubit.previous();
      expect(cubit.state.step, CreateCardStep.details);
    });
  });

  group('per-type rule validation', () {
    for (final variant in [
      CardVariant.selfDestruct,
      CardVariant.timeLocked,
      CardVariant.merchantLocked,
      CardVariant.categoryLocked,
    ]) {
      test(
        '${variant.label} requires a positive maximum spending limit',
        () async {
          cubit.selectVariant(variant);
          cubit.setNickname('Weekend');
          expect(cubit.next(), isTrue);
          expect(cubit.next(), isFalse);
          expect(
            cubit.state.error,
            'Enter a maximum spending limit for the card.',
          );
          cubit.goTo(CreateCardStep.review);
          expect(await cubit.submit(), isFalse);
          verifyNever(() => repo.createCard(any()));
          cubit.goTo(CreateCardStep.rules);
          for (final amount in [' ', '0', '-1', 'invalid']) {
            cubit.setMaxSpendLimit(amount);
            expect(cubit.next(), isFalse);
          }
          setValidRules();
          expect(cubit.next(), isTrue);
          expect(cubit.state.error, isNull);
        },
      );
    }

    test('multi-use self-destruct needs at least two uses', () {
      cubit.setNickname('Weekend');
      cubit.setMaxSpendLimit('10000');
      expect(cubit.next(), isTrue);

      cubit.setUsageLimitType(UsageLimitType.multiUse);
      cubit.setUsageLimit(1);
      expect(cubit.next(), isFalse);
      expect(cubit.state.error, 'Set at least 2 uses for a multi-use card.');

      cubit.setUsageLimit(3);
      expect(cubit.next(), isTrue);
      expect(cubit.state.step, CreateCardStep.review);
    });

    test('single-use self-destruct collapses the count to one use', () {
      cubit.setUsageLimitType(UsageLimitType.multiUse);
      cubit.setUsageLimit(5);
      expect(cubit.state.usageLimit, 5);

      cubit.setUsageLimitType(UsageLimitType.singleUse);
      expect(cubit.state.usageLimit, 1);
    });

    test('a nickname longer than 25 characters is rejected', () {
      cubit.setNickname('x' * 26);
      expect(cubit.next(), isTrue);
      expect(cubit.next(), isFalse);
      expect(cubit.state.error, 'Nickname must be 25 characters or fewer.');
    });

    test('time-locked needs a start, an end, and end after start', () {
      cubit.selectVariant(CardVariant.timeLocked);
      cubit.setMaxSpendLimit('10000');
      cubit.setNickname('Weekend');
      expect(cubit.next(), isTrue);

      expect(cubit.next(), isFalse);
      expect(cubit.state.error, 'Pick when the card becomes active.');

      cubit.setStart(DateTime.utc(2026, 10, 1));
      expect(cubit.next(), isFalse);
      expect(cubit.state.error, 'Pick when the card expires.');

      cubit.setEnd(DateTime.utc(2026, 9, 30));
      expect(cubit.next(), isFalse);
      expect(cubit.state.error, 'Expiry must be after the start.');

      cubit.setEnd(DateTime.utc(2026, 10, 31));
      expect(cubit.next(), isTrue);
    });

    test('budget-locked needs a positive monthly limit', () {
      cubit.selectVariant(CardVariant.budgetLocked);
      cubit.setNickname('Rent');
      expect(cubit.next(), isTrue);

      cubit.setMonthlyLimit('0');
      expect(cubit.next(), isFalse);
      expect(cubit.state.error, 'Enter a monthly budget for the card.');

      cubit.setMonthlyLimit('7000');
      expect(cubit.next(), isTrue);
    });

    test('merchant-locked needs at least one merchant', () {
      cubit.selectVariant(CardVariant.merchantLocked);
      cubit.setNickname('Stores');
      cubit.setMaxSpendLimit('10000');
      expect(cubit.next(), isTrue);

      cubit.addMerchant('   ');
      expect(cubit.next(), isFalse);
      expect(cubit.state.error, 'Add at least one allowed merchant.');

      cubit.addMerchant('  Jumia  ');
      expect(cubit.state.merchants.single, 'Jumia');
      expect(cubit.next(), isTrue);
    });

    test('category-locked needs at least one category', () {
      cubit.selectVariant(CardVariant.categoryLocked);
      cubit.setNickname('Food');
      cubit.setMaxSpendLimit('10000');
      expect(cubit.next(), isTrue);

      expect(cubit.next(), isFalse);
      expect(cubit.state.error, 'Select at least one allowed category.');

      cubit.toggleCategory(CardRestrictedCategory.groceries);
      cubit.toggleCategory(CardRestrictedCategory.entertainment);
      cubit.toggleCategory(CardRestrictedCategory.groceries);
      expect(cubit.state.categories, {CardRestrictedCategory.entertainment});
      expect(cubit.next(), isTrue);
    });

    test('switching type clears the previous type\'s rule fields', () {
      cubit.selectVariant(CardVariant.merchantLocked);
      cubit.addMerchant('Jumia');
      cubit.selectVariant(CardVariant.categoryLocked);
      expect(cubit.state.merchants, isEmpty);

      cubit.toggleCategory(CardRestrictedCategory.shopping);
      cubit.selectVariant(CardVariant.budgetLocked);
      expect(cubit.state.categories, isEmpty);
      expect(cubit.state.variant, CardVariant.budgetLocked);
    });
  });

  group('submit orchestration', () {
    for (final variant in CardVariant.values) {
      test('${variant.label} submits its generated name when blank', () async {
        cubit.selectVariant(variant);
        cubit.setNickname('   ');
        setValidRules();
        expect(cubit.next(), isTrue);
        expect(cubit.next(), isTrue);
        when(
          () => repo.createCard(any()),
        ).thenAnswer((_) async => sampleCard(id: 'new_1'));
        when(
          () => repo.addLock('new_1', any()),
        ).thenAnswer((_) async => sampleLock());
        when(
          () => repo.addMerchant('new_1', any()),
        ).thenAnswer((_) async => sampleMerchant());
        when(
          () => repo.addCategory('new_1', any()),
        ).thenAnswer((_) async => sampleCategory());

        expect(await cubit.submit(), isTrue);
        final request =
            verify(() => repo.createCard(captureAny())).captured.single
                as CreateCardRequest;
        expect(request.nickname, '${variant.label} Card');
        expect(
          request.maxSpendLimit,
          cubit.state.requiresMaxSpendLimit ? '10000.00' : null,
        );
        expect(cubit.state.nickname, '   ');
      });
    }

    test('self-destruct creates the card and attaches the lock', () async {
      expect(toReview(), isTrue);
      when(
        () => repo.createCard(any()),
      ).thenAnswer((_) async => sampleCard(id: 'new_1'));
      when(() => repo.addLock('new_1', any())).thenAnswer(
        (_) async => sampleLock(lockType: CardLockType.selfDestruct),
      );

      final ok = await cubit.submit();

      expect(ok, isTrue);
      verify(
        () => repo.createCard(
          const CreateCardRequest(
            nickname: 'Weekend',
            ruleType: CardLockType.selfDestruct,
            maxSpendLimit: '10000.00',
            monthlyLimit: null,
          ),
        ),
      ).called(1);
      verify(
        () => repo.addLock('new_1', AddLockRequest.selfDestruct(1)),
      ).called(1);
      verifyNever(() => repo.addMerchant(any(), any()));
      verifyNever(() => repo.addCategory(any(), any()));
      expect(cubit.state.isSubmitting, isFalse);
    });

    test('budget-locked sends monthlyLimit on the card and the lock', () async {
      cubit.selectVariant(CardVariant.budgetLocked);
      cubit.setNickname('Rent');
      expect(cubit.next(), isTrue);
      cubit.setMonthlyLimit('7000');
      expect(cubit.next(), isTrue);

      when(
        () => repo.createCard(any()),
      ).thenAnswer((_) async => sampleCard(id: 'new_1'));
      when(
        () => repo.addLock('new_1', any()),
      ).thenAnswer((_) async => sampleLock(lockType: CardLockType.budget));

      expect(await cubit.submit(), isTrue);

      verify(
        () => repo.createCard(
          const CreateCardRequest(
            nickname: 'Rent',
            ruleType: CardLockType.budget,
            maxSpendLimit: null,
            monthlyLimit: '7000.00',
            allowTopUp: true,
            notifyHalfSpent: true,
            notifyLowBalance: true,
            notifyBudgetReached: true,
          ),
        ),
      ).called(1);
      verify(
        () => repo.addLock('new_1', AddLockRequest.budget('7000.00')),
      ).called(1);
    });

    test('budget toggles travel with the create request', () async {
      cubit.selectVariant(CardVariant.budgetLocked);
      cubit.setNickname('Rent');
      expect(cubit.next(), isTrue);
      cubit.setMonthlyLimit('7000');
      cubit.setAllowTopUp(false);
      cubit.setNotifyLowBalance(false);
      expect(cubit.next(), isTrue);

      when(
        () => repo.createCard(any()),
      ).thenAnswer((_) async => sampleCard(id: 'new_1'));
      when(
        () => repo.addLock('new_1', any()),
      ).thenAnswer((_) async => sampleLock(lockType: CardLockType.budget));

      expect(await cubit.submit(), isTrue);

      verify(
        () => repo.createCard(
          const CreateCardRequest(
            nickname: 'Rent',
            ruleType: CardLockType.budget,
            monthlyLimit: '7000.00',
            allowTopUp: false,
            notifyHalfSpent: true,
            notifyLowBalance: false,
            notifyBudgetReached: true,
          ),
        ),
      ).called(1);
    });

    test('non-budget variants send the typed max spend cap', () async {
      cubit.setMaxSpendLimit('10000');
      expect(toReview(), isTrue);
      when(
        () => repo.createCard(any()),
      ).thenAnswer((_) async => sampleCard(id: 'new_1'));
      when(() => repo.addLock('new_1', any())).thenAnswer(
        (_) async => sampleLock(lockType: CardLockType.selfDestruct),
      );

      expect(await cubit.submit(), isTrue);

      verify(
        () => repo.createCard(
          const CreateCardRequest(
            nickname: 'Weekend',
            ruleType: CardLockType.selfDestruct,
            maxSpendLimit: '10000.00',
            monthlyLimit: null,
          ),
        ),
      ).called(1);
    });

    test('merchant variant posts the allowlist entries one per call', () async {
      cubit.selectVariant(CardVariant.merchantLocked);
      cubit.setNickname('Stores');
      cubit.setMaxSpendLimit('10000');
      expect(cubit.next(), isTrue);
      cubit.addMerchant('Jumia');
      cubit.addMerchant('Konga');
      expect(cubit.next(), isTrue);

      when(
        () => repo.createCard(any()),
      ).thenAnswer((_) async => sampleCard(id: 'new_1'));
      when(
        () => repo.addLock('new_1', any()),
      ).thenAnswer((_) async => sampleLock(lockType: CardLockType.merchant));
      when(
        () => repo.addMerchant('new_1', any()),
      ).thenAnswer((_) async => sampleMerchant());

      expect(await cubit.submit(), isTrue);

      verify(() => repo.addLock('new_1', AddLockRequest.merchant())).called(1);
      verify(
        () => repo.addMerchant(
          'new_1',
          const AddMerchantRequest(merchantName: 'Jumia'),
        ),
      ).called(1);
      verify(
        () => repo.addMerchant(
          'new_1',
          const AddMerchantRequest(merchantName: 'Konga'),
        ),
      ).called(1);
    });

    test('category variant posts an allowlist entry per selection', () async {
      cubit.selectVariant(CardVariant.categoryLocked);
      cubit.setNickname('Food');
      cubit.setMaxSpendLimit('10000');
      expect(cubit.next(), isTrue);
      cubit.toggleCategory(CardRestrictedCategory.groceries);
      cubit.toggleCategory(CardRestrictedCategory.dining);
      expect(cubit.next(), isTrue);

      when(
        () => repo.createCard(any()),
      ).thenAnswer((_) async => sampleCard(id: 'new_1'));
      when(
        () => repo.addLock('new_1', any()),
      ).thenAnswer((_) async => sampleLock(lockType: CardLockType.category));
      when(
        () => repo.addCategory('new_1', any()),
      ).thenAnswer((_) async => sampleCategory());

      expect(await cubit.submit(), isTrue);

      verify(() => repo.addLock('new_1', AddLockRequest.category())).called(1);
      verify(
        () => repo.addCategory(
          'new_1',
          const AddCategoryRequest(category: CardRestrictedCategory.groceries),
        ),
      ).called(1);
      verify(
        () => repo.addCategory(
          'new_1',
          const AddCategoryRequest(category: CardRestrictedCategory.dining),
        ),
      ).called(1);
    });

    test(
      'standard variants create without any lock or allowlist calls',
      () async {
        cubit.selectVariant(CardVariant.standard);
        expect(toReview(nickname: 'Plain'), isTrue);
        when(
          () => repo.createCard(any()),
        ).thenAnswer((_) async => sampleCard(id: 'new_1'));

        expect(await cubit.submit(), isTrue);

        verifyNever(() => repo.addLock(any(), any()));
        verifyNever(() => repo.addMerchant(any(), any()));
        verifyNever(() => repo.addCategory(any(), any()));
      },
    );

    test('a failed create returns false and surfaces the failure', () async {
      expect(toReview(), isTrue);
      when(() => repo.createCard(any())).thenThrow(
        const ApiFailure(kind: FailureKind.business, message: 'Limit reached'),
      );

      expect(await cubit.submit(), isFalse);
      expect(cubit.state.error, 'Limit reached');
      expect(cubit.state.isSubmitting, isFalse);
      verifyNever(() => repo.addLock(any(), any()));
    });

    test('an unexpected error keeps the card from being created', () async {
      expect(toReview(), isTrue);
      when(() => repo.createCard(any())).thenThrow(StateError('boom'));

      expect(await cubit.submit(), isFalse);
      expect(cubit.state.error, 'Something went wrong. Please try again.');
    });

    test('submit re-validates defensively when called early', () async {
      final ok = await cubit.submit();

      expect(ok, isFalse);
      expect(cubit.state.error, 'Enter a maximum spending limit for the card.');
      verifyNever(() => repo.createCard(any()));
    });

    test('a second submit is a no-op while one is in flight', () async {
      expect(toReview(), isTrue);
      final Completer<CardDto> completer = Completer<CardDto>();
      when(() => repo.createCard(any())).thenAnswer((_) => completer.future);

      final first = cubit.submit();
      final second = await cubit.submit();
      completer.complete(sampleCard(id: 'new_1'));
      await first;

      expect(second, isFalse);
      verify(() => repo.createCard(any())).called(1);
    });
  });

  group('money normalization', () {
    test('normalizeAmount pads to two decimals', () {
      expect(CreateCardCubit.normalizeAmount('10000'), '10000.00');
      expect(CreateCardCubit.normalizeAmount('1250.5'), '1250.50');
    });

    test('normalizeAmount rejects blanks, junk and zeros', () {
      expect(CreateCardCubit.normalizeAmount(''), isNull);
      expect(CreateCardCubit.normalizeAmount('  '), isNull);
      expect(CreateCardCubit.normalizeAmount('abc'), isNull);
      expect(CreateCardCubit.normalizeAmount('0'), isNull);
      expect(CreateCardCubit.normalizeAmount('-5'), isNull);
    });
  });
}

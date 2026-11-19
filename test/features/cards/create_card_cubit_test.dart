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

  CardCreationAccess networkAccess(List<CardProgramme> programmes) =>
      CardCreationAccess(
        plan: 'FREE',
        standardActive: 0,
        ruleBasedActive: 0,
        canCreateStandard: true,
        canCreateRuleBased: true,
        configured: true,
        customerReady: true,
        defaultBrand: 'Verve',
        issueFee: '2.50',
        programmes: programmes,
      );
  const verve = CardProgramme(brand: 'Verve', issueFee: '2.50');
  const mastercard = CardProgramme(brand: 'MasterCard', issueFee: '5.00');

  test('selects an available network and quotes its own fee', () async {
    when(
      repo.creationAccess,
    ).thenAnswer((_) async => networkAccess([verve, mastercard]));
    await cubit.checkAccess();
    expect(cubit.state.brand, 'Verve');
    cubit.selectBrand('MasterCard');
    expect(cubit.state.issueFee, '5.00');
    expect(cubit.cardRequest.brand, 'MasterCard');
    cubit.selectBrand('Visa');
    expect(cubit.state.brand, 'MasterCard');
  });

  test(
    'does not silently switch a removed network during submission',
    () async {
      when(
        repo.creationAccess,
      ).thenAnswer((_) async => networkAccess([verve, mastercard]));
      await cubit.checkAccess();
      cubit.selectBrand('MasterCard');
      toReview();
      when(repo.creationAccess).thenAnswer((_) async => networkAccess([verve]));
      expect(await cubit.submit(passcode: '1234', quotedFee: '5.00'), false);
      expect(cubit.state.brand, 'MasterCard');
      expect(cubit.state.error, 'Choose an available card network.');
    },
  );

  test('requires another fee review if programme fees change', () async {
    when(
      repo.creationAccess,
    ).thenAnswer((_) async => networkAccess([verve, mastercard]));
    await cubit.checkAccess();
    cubit.selectBrand('MasterCard');
    toReview();
    when(repo.creationAccess).thenAnswer(
      (_) async => networkAccess([
        verve,
        const CardProgramme(brand: 'MasterCard', issueFee: '6.00'),
      ]),
    );
    expect(await cubit.submit(passcode: '1234', quotedFee: '5.00'), false);
    expect(cubit.state.error, contains('fee has changed'));
  });

  test('a failed capacity check never submits a card', () async {
    when(repo.creationAccess).thenThrow(
      const ApiFailure(kind: FailureKind.network, message: 'offline'),
    );
    toReview();
    expect(await cubit.submit(passcode: '1234'), false);
    expect(cubit.state.error, 'offline');
    verifyNever(
      () => repo.createCard(any(), passcode: '1234', quotedFee: '0.00'),
    );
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
          expect(await cubit.submit(passcode: '1234'), isFalse);
          verifyNever(
            () => repo.createCard(any(), passcode: '1234', quotedFee: '0.00'),
          );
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
      expect(
        cubit.state.error,
        'Choose a merchant or enter one to set up after creation.',
      );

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

  group('atomic submission', () {
    for (final variant in CardVariant.values) {
      test(
        '${variant.label} sends its rules with a single creation request',
        () async {
          cubit.selectVariant(variant);
          cubit.setNickname('   ');
          setValidRules();
          expect(cubit.next(), isTrue);
          expect(cubit.next(), isTrue);
          when(
            () => repo.createCard(any(), passcode: '1234', quotedFee: '0.00'),
          ).thenAnswer((_) async => sampleCard(id: 'new_1'));
          expect(await cubit.submit(passcode: '1234'), isTrue);
          final request =
              verify(
                    () => repo.createCard(
                      captureAny(),
                      passcode: '1234',
                      quotedFee: '0.00',
                    ),
                  ).captured.single
                  as CreateCardRequest;
          expect(request.nickname, '${variant.label} Card');
          expect(
            request.maxSpendLimit,
            cubit.state.requiresMaxSpendLimit ? '10000.00' : null,
          );
          if (variant == CardVariant.standard) {
            expect(request.configuration, isNull);
          } else {
            expect(request.configuration?['config'], cubit.lockRequest.config);
            expect(request.ruleType, cubit.lockRequest.lockType);
            if (variant == CardVariant.merchantLocked) {
              expect(request.configuration?['merchants'], ['Jumia']);
            }
            if (variant == CardVariant.categoryLocked) {
              expect(request.configuration?['categories'], ['GROCERIES']);
            }
            if (variant == CardVariant.budgetLocked) {
              expect(request.monthlyLimit, '7000.00');
            }
          }

          expect(cubit.state.isSubmitting, isFalse);
        },
      );
    }

    test('budget preferences travel in the same request', () async {
      cubit.selectVariant(CardVariant.budgetLocked);
      setValidRules();
      cubit.next();
      cubit.next();
      cubit.setAllowTopUp(false);
      cubit.setNotifyLowBalance(false);
      when(
        () => repo.createCard(any(), passcode: '1234', quotedFee: '0.00'),
      ).thenAnswer((_) async => sampleCard());
      expect(await cubit.submit(passcode: '1234'), isTrue);
      final request =
          verify(
                () => repo.createCard(
                  captureAny(),
                  passcode: '1234',
                  quotedFee: '0.00',
                ),
              ).captured.single
              as CreateCardRequest;
      expect(request.allowTopUp, isFalse);
      expect(request.notifyLowBalance, isFalse);
    });

    test(
      'a failed atomic create stays retryable without follow-up writes',
      () async {
        expect(toReview(), isTrue);
        when(
          () => repo.createCard(any(), passcode: '1234', quotedFee: '0.00'),
        ).thenThrow(
          const ApiFailure(
            kind: FailureKind.business,
            message: 'Limit reached',
          ),
        );
        expect(await cubit.submit(passcode: '1234'), isFalse);
        expect(cubit.state.error, 'Limit reached');
        expect(cubit.state.isSubmitting, isFalse);
      },
    );

    test('an unexpected error leaves the form available for retry', () async {
      expect(toReview(), isTrue);
      when(
        () => repo.createCard(any(), passcode: '1234', quotedFee: '0.00'),
      ).thenThrow(StateError('boom'));
      expect(await cubit.submit(passcode: '1234'), isFalse);
      expect(cubit.state.error, 'Something went wrong. Please try again.');
    });

    test('invalid forms never reach the server', () async {
      expect(await cubit.submit(passcode: '1234'), isFalse);
      verifyNever(
        () => repo.createCard(any(), passcode: '1234', quotedFee: '0.00'),
      );
    });

    test('a second submit is ignored while creation is in flight', () async {
      expect(toReview(), isTrue);
      final completion = Completer<CardDto>();
      when(
        () => repo.createCard(any(), passcode: '1234', quotedFee: '0.00'),
      ).thenAnswer((_) => completion.future);
      final first = cubit.submit(passcode: '1234');
      expect(await cubit.submit(passcode: '1234'), isFalse);
      completion.complete(sampleCard());
      expect(await first, isTrue);
      verify(
        () => repo.createCard(any(), passcode: '1234', quotedFee: '0.00'),
      ).called(1);
    });
  });

  group('money normalization', () {
    test('normalizeAmount pads to two decimals', () {
      expect(CreateCardCubit.normalizeAmount('10000'), '10000.00');
      expect(CreateCardCubit.normalizeAmount('1250.5'), '1250.50');
    });

    test(
      'money parsing preserves large exact values and rejects silent rounding',
      () {
        expect(
          CreateCardCubit.normalizeAmount('999999999999.99'),
          '999999999999.99',
        );
        for (final value in [
          '1.001',
          'Infinity',
          'NaN',
          '1e3',
          '1000000000000',
        ]) {
          expect(CreateCardCubit.normalizeAmount(value), isNull);
        }
      },
    );
    test('normalizeAmount rejects blanks, junk and zeros', () {
      expect(CreateCardCubit.normalizeAmount(''), isNull);
      expect(CreateCardCubit.normalizeAmount('  '), isNull);
      expect(CreateCardCubit.normalizeAmount('abc'), isNull);
      expect(CreateCardCubit.normalizeAmount('0'), isNull);
      expect(CreateCardCubit.normalizeAmount('-5'), isNull);
    });
  });
}

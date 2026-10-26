import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/features/cards/create_card_cubit.dart';
import 'package:bonde/features/cards/data/card_models.dart';
import 'package:bonde/features/cards/data/cards_repository.dart';
import 'package:bonde/features/cards/edit_card_rules_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'cards_samples.dart';

class _Repo extends Mock implements CardsRepository {}

class _Log extends Mock implements LoggingService {}

void main() {
  late _Repo repo;
  late _Log log;
  setUp(() {
    repo = _Repo();
    log = _Log();
    when(
      () => repo.updateRules(any(), any(), passcode: '1234', rulesVersion: 1),
    ).thenAnswer((_) async => sampleCard());
  });

  EditCardRulesCubit form({
    CardLockType? type,
    Map<String, dynamic> config = const {},
    List<CardMerchantDto> merchants = const [],
    List<CardCategoryDto> categories = const [],
  }) {
    final cubit = EditCardRulesCubit(
      repo,
      log,
      card: sampleCard(maxSpendLimit: '50.00'),
      locks: [if (type != null) sampleLock(lockType: type, config: config)],
      merchants: merchants,
      categories: categories,
    );
    addTearDown(cubit.close);
    return cubit;
  }

  test(
    'standard edits update the existing card without creating a card',
    () async {
      final cubit = form();
      cubit.setNickname('Renamed');
      expect(await cubit.submit(passcode: '1234'), isTrue);
      verify(
        () => repo.updateRules(
          'card_1',
          {'nickname': 'Renamed'},
          passcode: '1234',
          rulesVersion: 1,
        ),
      ).called(1);
    },
  );

  test(
    'self-destruct preloads usage, sends the existing lock id and normalized limit',
    () async {
      final cubit = form(
        type: CardLockType.selfDestruct,
        config: {'usageLimit': 3, 'usageCount': 1},
      );
      expect(cubit.state.usageLimitType, UsageLimitType.multiUse);
      expect(cubit.state.usageLimit, 3);
      cubit.setMaxSpendLimit('100');
      cubit.setUsageLimit(5);
      expect(await cubit.submit(passcode: '1234'), isTrue);
      final changes =
          verify(
                () => repo.updateRules(
                  'card_1',
                  captureAny(),
                  passcode: '1234',
                  rulesVersion: 1,
                ),
              ).captured.single
              as Map;
      expect(changes['maxSpendLimit'], '100.00');
      expect(changes['lock'], {
        'id': 'lock_1',
        'config': {'usageLimit': 5},
      });
    },
  );

  test('time window is prefilled and encoded in UTC', () async {
    final cubit = form(
      type: CardLockType.time,
      config: {'start': '2026-10-01T10:00:00Z', 'end': '2026-10-31T21:00:00Z'},
    );
    expect(cubit.state.start!.toUtc(), DateTime.utc(2026, 10, 1, 10));
    expect(await cubit.submit(passcode: '1234'), isTrue);
    final changes =
        verify(
              () => repo.updateRules(
                'card_1',
                captureAny(),
                passcode: '1234',
                rulesVersion: 1,
              ),
            ).captured.single
            as Map;
    expect((changes['lock'] as Map)['config'], {
      'start': '2026-10-01T10:00:00.000Z',
      'end': '2026-10-31T21:00:00.000Z',
    });
  });

  test(
    'merchant edits retain codes for existing entries and replace removed names',
    () async {
      final merchant = sampleMerchant(
        merchantName: 'Amazon',
      ).copyWith(merchantCode: 'identity:amazon-code');
      final cubit = form(type: CardLockType.merchant, merchants: [merchant]);
      cubit.addMerchant('catalog:netflix:1');
      expect(await cubit.submit(passcode: '1234'), isTrue);
      final changes =
          verify(
                () => repo.updateRules(
                  'card_1',
                  captureAny(),
                  passcode: '1234',
                  rulesVersion: 1,
                ),
              ).captured.single
              as Map;
      expect(changes['merchants'], [
        'identity:amazon-code',
        'catalog:netflix:1',
      ]);
    },
  );

  test(
    'category edits prefill only allowed entries and encode backend enums',
    () async {
      final cubit = form(
        type: CardLockType.category,
        categories: [
          sampleCategory(
            category: CardRestrictedCategory.groceries,
          ).copyWith(isAllowed: true),
          sampleCategory(
            category: CardRestrictedCategory.shopping,
          ).copyWith(isAllowed: false),
        ],
      );
      expect(cubit.state.categories, {CardRestrictedCategory.groceries});
      expect(await cubit.submit(passcode: '1234'), isTrue);
      final changes =
          verify(
                () => repo.updateRules(
                  'card_1',
                  captureAny(),
                  passcode: '1234',
                  rulesVersion: 1,
                ),
              ).captured.single
              as Map;
      expect(changes['categories'], ['GROCERIES']);
    },
  );

  test(
    'budget edits save the cap and notification preferences together',
    () async {
      final cubit = form(
        type: CardLockType.budget,
        config: {'monthlyLimit': '20000.00'},
      );
      cubit.setMonthlyLimit('500');
      cubit.setAllowTopUp(false);
      cubit.setNotifyHalfSpent(false);
      expect(await cubit.submit(passcode: '1234'), isTrue);
      final changes =
          verify(
                () => repo.updateRules(
                  'card_1',
                  captureAny(),
                  passcode: '1234',
                  rulesVersion: 1,
                ),
              ).captured.single
              as Map;
      expect(changes['monthlyLimit'], '500.00');
      expect(changes['allowTopUp'], isFalse);
      expect(changes['notifyHalfSpent'], isFalse);
      expect((changes['lock'] as Map)['config'], {'monthlyLimit': '500.00'});
    },
  );

  test('validation prevents saving missing required limits', () async {
    final cubit = form(
      type: CardLockType.selfDestruct,
      config: {'usageLimit': 1},
    );
    cubit.setMaxSpendLimit('');
    expect(await cubit.submit(passcode: '1234'), isFalse);
    expect(cubit.state.error, contains('maximum spending limit'));
    verifyNever(
      () => repo.updateRules(any(), any(), passcode: '1234', rulesVersion: 1),
    );
  });

  test(
    'failed save preserves form values and surfaces the server message',
    () async {
      final cubit = form();
      cubit.setNickname('Keep this name');
      when(
        () => repo.updateRules(any(), any(), passcode: '1234', rulesVersion: 1),
      ).thenThrow(
        const ApiFailure(kind: FailureKind.network, message: 'Connection lost'),
      );
      expect(await cubit.submit(passcode: '1234'), isFalse);
      expect(cubit.state.nickname, 'Keep this name');
      expect(cubit.state.error, 'Connection lost');
      expect(cubit.state.isSubmitting, isFalse);
    },
  );
}

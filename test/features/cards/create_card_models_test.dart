import 'package:bonde/features/cards/data/card_models.dart';
import 'package:bonde/features/cards/data/create_card_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CreateCardRequest', () {
    test('serializes nickname and money fields', () {
      expect(
        const CreateCardRequest(
          nickname: 'Grocery run',
          maxSpendLimit: '15000.00',
        ).toJson(),
        <String, dynamic>{
          'nickname': 'Grocery run',
          'maxSpendLimit': '15000.00',
          'monthlyLimit': null,
          'allowTopUp': null,
          'notifyHalfSpent': null,
          'notifyLowBalance': null,
          'notifyBudgetReached': null,
        },
      );
    });

    test('budget cards send monthlyLimit instead', () {
      expect(
        const CreateCardRequest(
          nickname: 'Rent',
          monthlyLimit: '7000.00',
        ).toJson(),
        <String, dynamic>{
          'nickname': 'Rent',
          'maxSpendLimit': null,
          'monthlyLimit': '7000.00',
          'allowTopUp': null,
          'notifyHalfSpent': null,
          'notifyLowBalance': null,
          'notifyBudgetReached': null,
        },
      );
    });
  });

  group('AddLockRequest builders', () {
    test('selfDestruct carries the usage count', () {
      expect(
        AddLockRequest.selfDestruct(3).toJson(),
        <String, dynamic>{
          'lockType': 'SELF_DESTRUCT',
          'config': <String, dynamic>{'usageLimit': 3},
          'isActive': true,
        },
      );
    });

    test('time carries a UTC ISO window', () {
      final request = AddLockRequest.time(
        start: DateTime.utc(2026, 10, 1, 9),
        end: DateTime.utc(2026, 10, 31, 18, 30),
      );
      expect(request.toJson(), <String, dynamic>{
        'lockType': 'TIME',
        'config': <String, dynamic>{
          'start': '2026-10-01T09:00:00.000Z',
          'end': '2026-10-31T18:30:00.000Z',
        },
        'isActive': true,
      });
    });

    test('budget, merchant and category lock types serialize directly', () {
      expect(AddLockRequest.budget('7000.00').toJson(), <String, dynamic>{
        'lockType': 'BUDGET',
        'config': <String, dynamic>{'monthlyLimit': '7000.00'},
        'isActive': true,
      });
      expect(AddLockRequest.merchant().toJson(), <String, dynamic>{
        'lockType': 'MERCHANT',
        'config': <String, dynamic>{},
        'isActive': true,
      });
      expect(AddLockRequest.category().toJson(), <String, dynamic>{
        'lockType': 'CATEGORY',
        'config': <String, dynamic>{},
        'isActive': true,
      });
    });

    test('round-trips through fromJson', () {
      final request = AddLockRequest.budget('7000.00');
      expect(
        AddLockRequest.fromJson(request.toJson()),
        isA<AddLockRequest>()
            .having((r) => r.lockType, 'lockType', CardLockType.budget)
            .having(
              (r) => r.config['monthlyLimit'],
              'monthlyLimit',
              '7000.00',
            ),
      );
    });
  });

  group('Allowlist requests', () {
    test('AddMerchantRequest serializes its name', () {
      expect(const AddMerchantRequest(merchantName: 'Jumia').toJson(), <String, dynamic>{
        'merchantName': 'Jumia',
        'merchantCode': null,
      });
    });

    test('AddCategoryRequest serializes the enum and defaults to allowed', () {
      expect(
        const AddCategoryRequest(
          category: CardRestrictedCategory.groceries,
        ).toJson(),
        <String, dynamic>{'category': 'GROCERIES', 'isAllowed': true},
      );
      expect(
        AddCategoryRequest.fromJson(
          const AddCategoryRequest(
            category: CardRestrictedCategory.entertainment,
          ).toJson(),
        ).category,
        CardRestrictedCategory.entertainment,
      );
    });
  });
}
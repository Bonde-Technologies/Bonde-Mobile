import 'package:bonde/features/cards/data/card_models.dart';
import 'package:flutter_test/flutter_test.dart';

import 'cards_samples.dart';

void main() {
  group('CardDto fromJson', () {
    test('decodes an active card and derives its display helpers', () {
      final card = CardDto.fromJson(
        cardJson(expirationDate: '2030-01-01T00:00:00.000Z'),
      );

      expect(card.id, 'card_1');
      expect(card.status, CardStatus.active);
      expect(card.cardName, 'Weekend spending');
      expect(card.maskedNumber, '•••• •••• •••• 4242');
      expect(
        RegExp(r'^\d{2}/\d{2}$').hasMatch(card.expiryLabel),
        isTrue,
        reason: 'expiryLabel is a MM/yy string regardless of local timezone',
      );
      expect(card.hasMonthlyLimit, isTrue);
      expect(card.spendLimitLabel, '₦2,500.00 / ₦20,000.00');
      expect(card.budgetProgress, closeTo(0.125, 0.0001));
      expect(card.canCancel, isTrue);
      expect(card.stateStatus, CardStateStatus.active);
      expect(card.isExpired, isFalse);
      expect(card.cardTypeLabel, 'Virtual');
    });

    test(
      'monthly presentation uses current booked spending and retirement overrides provider state',
      () {
        final card = CardDto.fromJson({
          ...cardJson(),
          'totalSpent': '999999.00',
          'monthlySpent': '10.00',
          'retiredAt': '2026-10-26T00:00:00Z',
          'retirementStatus': 'RETIRING',
          'status': 'ACTIVE',
        });
        expect(card.spendLimitLabel, '₦10.00 / ₦20,000.00');
        expect(card.isRetired, isTrue);
        expect(card.canCancel, isFalse);
        expect(card.stateLabel, 'Destroyed');
      },
    );

    test('primary card type remains visible when legacy locks need repair', () {
      final card = CardDto.fromJson({
        ...cardJson(),
        'creationLockType': 'MERCHANT',
        'effectiveStatus': 'REVIEW',
      });
      expect(card.variantFor([]), CardVariant.merchantLocked);
      expect(card.stateLabel, 'Review required');
      expect(card.stateStatus, CardStateStatus.paused);
    });
    test('null nickname and missing limit degrade gracefully', () {
      final card = CardDto.fromJson(
        cardJson(
          nickname: null,
          monthlyLimit: null,
          externalReferenceId: 'flw-1',
        ),
      );

      expect(card.cardName, 'Virtual card');
      expect(card.hasMonthlyLimit, isFalse);
      expect(card.spendLimitLabel, isNull);
      expect(card.budgetProgress, 0);
      expect(card.canCancel, isTrue);
    });

    test('expired and destroyed cards report their state', () {
      final expired = CardDto.fromJson(
        cardJson(status: 'ACTIVE', expirationDate: '2026-01-01T00:00:00.000Z'),
      );
      final destroyed = CardDto.fromJson(cardJson(status: 'CANCELLED'));

      expect(expired.stateStatus, CardStateStatus.expired);
      expect(expired.stateLabel, 'Expired');
      expect(destroyed.stateStatus, CardStateStatus.destroyed);
      expect(destroyed.stateLabel, 'Closed');
      expect(destroyed.canCancel, isFalse);
    });
  });

  group('cardVariantFromLocks', () {
    test('self-destruct wins over every other lock', () {
      final locks = <CardLockDto>[
        sampleLock(lockType: CardLockType.merchant),
        sampleLock(lockType: CardLockType.time),
        sampleLock(lockType: CardLockType.selfDestruct),
      ];

      expect(cardVariantFromLocks(locks), CardVariant.selfDestruct);
    });

    test('fallback precedence after self-destruct', () {
      expect(
        cardVariantFromLocks([sampleLock(lockType: CardLockType.merchant)]),
        CardVariant.merchantLocked,
      );
      expect(
        cardVariantFromLocks([sampleLock(lockType: CardLockType.time)]),
        CardVariant.timeLocked,
      );
      expect(
        cardVariantFromLocks([sampleLock(lockType: CardLockType.category)]),
        CardVariant.categoryLocked,
      );
      expect(
        cardVariantFromLocks([sampleLock(lockType: CardLockType.budget)]),
        CardVariant.budgetLocked,
      );
      expect(cardVariantFromLocks(const []), CardVariant.standard);
    });

    test('inactive locks do not contribute a badge', () {
      expect(
        cardVariantFromLocks([
          sampleLock(lockType: CardLockType.merchant, isActive: false),
        ]),
        CardVariant.standard,
      );
    });
  });

  group('CardTransaction', () {
    test('decodes a settled payment with its display helpers', () {
      final txn = CardTransaction.fromJson(transactionJson());

      expect(txn.type, CardTransactionType.payment);
      expect(txn.status, CardTransactionStatus.success);
      expect(txn.approvalStatus, CardApprovalStatus.approved);
      expect(txn.title, 'Spotify');
      expect(txn.isPositive, isFalse);
      expect(txn.isSettled, isTrue);
      expect(txn.amountDisplay, '₦14.00');
      // Formatting is timezone-local by design, so only assert its shape.
      expect(txn.timestampDisplay, contains(', '));
    });

    test('falls back to a type label and reads deposits as positive', () {
      final txn = sampleTransaction(
        type: CardTransactionType.deposit,
        description: null,
        status: CardTransactionStatus.pending,
        approvalStatus: CardApprovalStatus.pending,
      );

      expect(txn.title, 'Deposit');
      expect(txn.isPositive, isTrue);
      expect(txn.isSettled, isFalse);
    });

    test('a FAIL status is never settled', () {
      final txn = sampleTransaction(status: CardTransactionStatus.fail);

      expect(txn.isSettled, isFalse);
    });
  });

  group('Card sub-resources', () {
    test('CardLockDto defaults config and isActive', () {
      final lock = CardLockDto.fromJson(lockJson());

      expect(lock.lockType, CardLockType.selfDestruct);
      expect(lock.config, isEmpty);
      expect(lock.isActive, isTrue);
    });

    test('CardCategoryDto decodes its enum and label', () {
      final category = CardCategoryDto.fromJson(categoryJson());

      expect(category.category, CardRestrictedCategory.travelHotel);
      expect(category.isAllowed, isTrue);
      expect(category.label, 'Travel & Hotels');
    });

    test('CardMerchantDto and CardHistoryDto decode arrays', () {
      expect(CardMerchantDto.fromJson(merchantJson()).merchantName, 'Google');
      expect(CardHistoryDto.fromJson(historyJson()).event, 'update');
    });
  });
}

import 'package:bonde/features/approvals/data/approval_item.dart';
import 'package:flutter_test/flutter_test.dart';

import 'approval_samples.dart';

void main() {
  group('kind derivation', () {
    test('a one-time, non-flagged charge is a purchase', () {
      final item = sampleApproval();
      expect(item.kind, ApprovalKind.purchase);
      expect(item.screenTitle, 'Purchase Approval');
      expect(item.subtitleText, 'One-Time Purchase');
    });

    test('a recurring charge without a next date is a subscription', () {
      final item = sampleApproval(
        frequency: ApprovalFrequency.monthly,
        isRecurring: true,
      );
      expect(item.kind, ApprovalKind.subscription);
      expect(item.screenTitle, 'Subscription Approval');
      expect(item.subtitleText, 'New Subscription');
    });

    test('a recurring charge with a next date is a renewal', () {
      final item = sampleApproval(
        frequency: ApprovalFrequency.monthly,
        isRecurring: true,
        renewalDate: DateTime.utc(2026, 10, 1),
      );
      expect(item.kind, ApprovalKind.renewal);
      expect(item.screenTitle, 'Renewal Approval');
      expect(item.subtitleText, 'Subscription Renewal');
    });

    test('a threshold-flagged charge is a security review', () {
      final item = sampleApproval(thresholdWarning: true);
      expect(item.kind, ApprovalKind.securityReview);
      expect(item.screenTitle, 'Security Review');
      expect(item.subtitleText, 'Flagged for Review');
    });
  });

  group('display derivations', () {
    test('avatar letter and stable colour seed come from the title', () {
      final item = sampleApproval(description: 'google play');
      expect(item.avatarLetter, 'G');
      expect(item.avatarSeed, item.title.hashCode.abs());
    });

    test('avatar falls back to a star for an empty title', () {
      final item = sampleApproval(description: '');
      expect(item.title, 'Transaction approval');
      expect(item.avatarLetter, 'T');
    });

    test('billing tag and period follow the frequency', () {
      expect(
        sampleApproval(frequency: ApprovalFrequency.monthly).billingTag,
        'MONTHLY',
      );
      expect(
        sampleApproval(frequency: ApprovalFrequency.monthly).billingPeriod,
        '/mo',
      );
      expect(
        sampleApproval(frequency: ApprovalFrequency.yearly).billingPeriod,
        '/yr',
      );
      expect(
        sampleApproval(frequency: ApprovalFrequency.oneTime).billingPeriod,
        '',
      );
    });

    test('amountDisplay uses the NGN naira symbol', () {
      expect(
        sampleApproval(amount: '15.00', currency: 'NGN').amountDisplay,
        '₦15.00',
      );
    });

    test('amountDisplay falls back to the currency code', () {
      expect(
        sampleApproval(amount: '15.00', currency: 'USD').amountDisplay,
        'USD 15.00',
      );
    });

    test('recurring estimate annualises a monthly charge', () {
      final item = sampleApproval(
        frequency: ApprovalFrequency.monthly,
        isRecurring: true,
        amount: '14.00',
      );
      expect(item.recurringEstimate, 'Estimated annual cost: ₦168.00/yr');
    });

    test('one-time charges have no recurring estimate', () {
      expect(sampleApproval().recurringEstimate, isNull);
    });

    test('renewal text renders the next occurrence date', () {
      final item = sampleApproval(
        frequency: ApprovalFrequency.monthly,
        isRecurring: true,
        renewalDate: DateTime.utc(2026, 10, 1),
      );
      expect(item.renewalText, 'Renews on 01 Oct 2026');
    });

    test('card label includes the brand and last four', () {
      expect(sampleApproval().cardLabel, 'Virtual •••• 4829');
    });

    test('category label capitalises the transaction type', () {
      expect(sampleApproval().categoryLabel, 'Payment');
    });
  });

  group('risk & recommendation', () {
    test('only threshold-flagged charges surface risk factors', () {
      expect(sampleApproval().riskFactors, isEmpty);
      expect(sampleApproval(thresholdWarning: true).riskFactors, hasLength(1));
    });

    test('the AI recommendation embeds the amount', () {
      expect(
        sampleApproval(amount: '120.00').aiRecommendation,
        contains('₦120.00'),
      );
    });
  });

  group('codegen mapping', () {
    test('fromJson flattens the nested transaction and card', () {
      final item = ApprovalItem.fromJson(approvalJson());
      expect(item.id, 'approval_1');
      expect(item.status, ApprovalStatus.pending);
      expect(item.title, 'Apple Music');
      expect(item.amount, '14.00');
      expect(item.currency, 'NGN');
      expect(item.kind, ApprovalKind.renewal);
      expect(item.cardNumberLast4, '4829');
      expect(item.cardLabel, 'Virtual •••• 4829');
      expect(item.notes, 'Brand kit');
    });

    test('fromJson maps an APPROVED wire value', () {
      final item = ApprovalItem.fromJson(approvalJson(status: 'APPROVED'));
      expect(item.status, ApprovalStatus.approved);
    });
  });
}

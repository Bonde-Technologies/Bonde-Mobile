import 'package:bonde/features/chats/data/chats_repository.dart';
import 'package:bonde/features/chats/presentation/service_purchase_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import '../../helpers/finance_owner_fixture.dart';

class _Repository extends Mock implements ChatsRepository {}

Map<String, dynamic> quote() => {
  'id': 'quote-1',
  'name': 'Ikeja prepaid electricity',
  'beneficiary': '1234567890',
  'beneficiaryName': 'Verified customer',
  'phone': '08000000003',
  'amount': '1000.00',
  'fee': '25.00',
  'providerFee': '25.00',
  'total': '1025.00',
  'expiresAt': DateTime.now().add(const Duration(minutes: 5)).toIso8601String(),
};

void main() {
  testWidgets('bill review shows recipient and fees without paying on open', (
    tester,
  ) async {
    final repo = _Repository();
    await tester.pumpWidget(
      MaterialApp(
        home: ownedFinance(
          ServicePurchaseScreen(quote: quote(), repository: repo),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Review bill payment'), findsOneWidget);
    expect(find.text('Beneficiary'), findsOneWidget);
    expect(find.text('1234567890'), findsOneWidget);
    expect(find.text('Fee'), findsOneWidget);
    expect(find.text('₦25.00'), findsOneWidget);
    expect(find.text('Approve and pay'), findsOneWidget);
    verifyNever(() => repo.serviceProof(any(), any()));
    verifyNever(() => repo.purchaseService(any(), any(), any()));
  });
  for (final status in ['PENDING', 'SUCCEEDED']) {
    testWidgets('prepaid token is visible only after success: $status', (
      tester,
    ) async {
      final repo = _Repository();
      await tester.pumpWidget(
        MaterialApp(
          home: ownedFinance(
            ServicePurchaseScreen(
              quote: quote(),
              repository: repo,
              existingOrder: {
                'id': 'order-1',
                'status': status,
                'rechargeToken': '1234-5678-9012-3456',
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      if (status == 'SUCCEEDED') {
        expect(find.text('Prepaid token'), findsOneWidget);
        expect(find.text('1234-5678-9012-3456'), findsOneWidget);
      } else {
        expect(find.text('Prepaid token'), findsNothing);
        expect(find.text('1234-5678-9012-3456'), findsNothing);
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}

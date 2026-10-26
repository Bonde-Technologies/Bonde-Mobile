import 'dart:convert';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/features/finance/finance_repository.dart';
import 'package:bonde/features/finance/finance_screen.dart';
import 'package:bonde/features/finance/secure_card_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockApi extends Mock implements ApiClient {}

class MockStorage extends Mock implements FlutterSecureStorage {}

Response<T> response<T>(T value) => Response(
  data: value,
  requestOptions: RequestOptions(path: '/'),
);

void main() {
  test(
    'retries the same financial command with the original encrypted idempotency key',
    () async {
      final api = MockApi(), storage = MockStorage();
      String? pending;
      final keys = <String>[];
      when(
        () => storage.read(key: any(named: 'key')),
      ).thenAnswer((_) async => pending);
      when(
        () => storage.write(
          key: any(named: 'key'),
          value: any(named: 'value'),
        ),
      ).thenAnswer((call) async {
        pending = call.namedArguments[#value] as String;
      });
      when(() => storage.delete(key: any(named: 'key'))).thenAnswer((_) async {
        pending = null;
      });
      when(
        () => api.get<Map<String, dynamic>>('/finance/overview'),
      ).thenAnswer((_) async => response({'userId': 'user'}));
      when(
        () => api.post<Map<String, dynamic>>(
          '/finance/proof',
          data: any(named: 'data'),
        ),
      ).thenAnswer((_) async => response({'proof': 'bound-proof'}));
      var calls = 0;
      when(
        () => api.postIdempotent<Map<String, dynamic>>(
          '/finance/operations',
          data: any(named: 'data'),
          key: any(named: 'key'),
        ),
      ).thenAnswer((call) async {
        keys.add(call.namedArguments[#key] as String);
        if (calls++ == 0) throw Exception('Response was lost');
        return response({'id': 'operation', 'status': 'SUCCEEDED'});
      });
      final repository = FinanceRepository(api, storage: storage);
      final command = {
        'kind': 'ALLOCATE',
        'currency': 'NGN',
        'amount': '100.00',
        'fee': '0.00',
        'cardId': 'card',
      };
      await expectLater(repository.execute(command, '1234'), throwsException);
      expect((jsonDecode(pending!) as Map<String,dynamic>)['command'], jsonEncode(command));
      expect(pending, isNot(contains('1234')));
      await repository.execute(command, '1234');
      expect(keys.length, 2);
      expect(keys[0], keys[1]);
      expect(pending, isNull);
    },
  );

  test(
    'secure display contains only the scoped provider token and escapes script injection',
    () {
      final html = secureCardHtml({
        'token': '</script><script>alert(1)</script>',
        'cardId': 'card',
      }, false);
      expect(html, contains(r'\u003c/script>'));
      expect(html, isNot(contains('<script>alert(1)')));
      expect(html, contains('Content-Security-Policy'));
      expect(html, isNot(contains('JavascriptChannel')));
    },
  );

  testWidgets(
    'live wallet distinguishes available money, card allocations and holds',
    (tester) async {
      final api = MockApi();
      when(() => api.get<Map<String, dynamic>>('/finance/overview')).thenAnswer(
        (_) async => response({
          'userId': 'user',
          'capabilities': {'enabled': true, 'configured': false},
          'customer': {'status': 'PENDING'},
          'wallets': [
            {
              'currency': 'NGN',
              'balance': '100.00',
              'allocated': '50.00',
              'held': '20.00',
            },
            {
              'currency': 'USD',
              'balance': '0.00',
              'allocated': '0.00',
              'held': '0.00',
            },
          ],
        }),
      );
      for (final resource in [
        'cards',
        'operations',
        'approvals',
        'merchants',
        'activity',
      ]) {
        when(
          () => api.get<List<dynamic>>('/finance/$resource'),
        ).thenAnswer((_) async => response(<dynamic>[]));
      }
      final storage = MockStorage();
      when(
        () => storage.read(key: any(named: 'key')),
      ).thenAnswer((_) async => null);
      await tester.pumpWidget(
        MaterialApp(
          home: FinanceScreen(
            repository: FinanceRepository(api, storage: storage),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('NGN 100.00'), findsOneWidget);
      expect(
        find.text('Allocated to cards: 50.00 · Pending: 20.00'),
        findsOneWidget,
      );
      final setup = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Complete identity setup'),
      );
      expect(setup.onPressed, isNull);
      await tester.scrollUntilVisible(
        find.text(
          'USD funding and conversion are awaiting programme validation.',
        ),
        200,
      );
      expect(
        find.text(
          'USD funding and conversion are awaiting programme validation.',
        ),
        findsOneWidget,
      );
    },
  );
}

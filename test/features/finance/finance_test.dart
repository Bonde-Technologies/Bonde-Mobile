import 'dart:convert';

import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/features/finance/finance_repository.dart';
import 'package:bonde/features/finance/finance_setup_screen.dart';
import 'package:bonde/features/finance/secure_card_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/finance_owner_fixture.dart';

class MockApi extends Mock implements ApiClient {}

class MockStorage extends Mock implements FlutterSecureStorage {}

Response<T> response<T>(T value) => Response(
  data: value,
  requestOptions: RequestOptions(path: '/'),
);

void main() {
  setUpAll(() => registerFallbackValue(CancelToken()));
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
        () => api.get<Map<String, dynamic>>(
          '/finance/overview',
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenAnswer((_) async => response({'userId': 'user'}));
      when(
        () => api.post<Map<String, dynamic>>(
          '/finance/proof',
          data: any(named: 'data'),
        ),
      ).thenAnswer((_) async => response({'proof': 'bound-proof'}));
      when(
        () => api.get<Map<String, dynamic>>(
          any(that: startsWith('/finance/operation-key/')),
        ),
      ).thenThrow(
        const ApiFailure(
          kind: FailureKind.business,
          message: 'Not found',
          statusCode: 404,
        ),
      );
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
      expect(
        (jsonDecode(pending!) as Map<String, dynamic>)['command'],
        jsonEncode(command),
      );
      expect(pending, isNot(contains('1234')));
      await repository.execute(command, '1234');
      expect(keys.length, 2);
      expect(keys[0], keys[1]);
      expect(pending, isNull);
    },
  );

  for (final status in ['SUCCEEDED', 'PENDING', 'REVERSED']) {
    test(
      'recovers an existing $status operation without another proof or POST',
      () async {
        final api = MockApi(), storage = MockStorage();
        final command = {
          'kind': 'WITHDRAW',
          'currency': 'NGN',
          'amount': '100.00',
          'fee': '5.00',
        };
        var cleared = false;
        when(
          () => api.get<Map<String, dynamic>>(
            '/finance/overview',
            cancelToken: any(named: 'cancelToken'),
          ),
        ).thenAnswer((_) async => response({'userId': 'user'}));
        when(() => storage.read(key: any(named: 'key'))).thenAnswer(
          (_) async => jsonEncode({
            'command': jsonEncode(command),
            'key': 'original-key',
          }),
        );
        when(() => storage.delete(key: any(named: 'key'))).thenAnswer((
          _,
        ) async {
          cleared = true;
        });
        when(
          () => api.get<Map<String, dynamic>>(
            '/finance/operation-key/original-key',
          ),
        ).thenAnswer(
          (_) async => response({'id': 'operation', 'status': status}),
        );
        final repository = FinanceRepository(api, storage: storage);
        expect((await repository.execute(command, '1234'))['status'], status);
        expect(cleared, status != 'PENDING');
        verifyNever(
          () => api.post<Map<String, dynamic>>(
            '/finance/proof',
            data: any(named: 'data'),
          ),
        );
        verifyNever(
          () => api.postIdempotent<Map<String, dynamic>>(
            '/finance/operations',
            data: any(named: 'data'),
            key: any(named: 'key'),
          ),
        );
      },
    );
  }

  for (final outcome in ['SUPERSEDED', 'PENDING', 'NETWORK_ERROR']) {
    test('safely fences a missing old payment key: $outcome', () async {
      final api = MockApi(), storage = MockStorage();
      const oldCommand = {
        'kind': 'ALLOCATE',
        'currency': 'NGN',
        'amount': '10.00',
        'fee': '0.00',
      };
      const newCommand = {
        'kind': 'WITHDRAW',
        'currency': 'NGN',
        'amount': '20.00',
        'fee': '0.00',
      };
      var pending = jsonEncode({
        'command': jsonEncode(oldCommand),
        'key': 'old-key',
      });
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
      when(
        () => storage.delete(key: any(named: 'key')),
      ).thenAnswer((_) async {});
      when(
        () => api.get<Map<String, dynamic>>(
          '/finance/overview',
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenAnswer((_) async => response({'userId': 'user'}));
      when(
        () => api.get<Map<String, dynamic>>('/finance/operation-key/old-key'),
      ).thenThrow(
        const ApiFailure(
          kind: FailureKind.business,
          message: 'Not found',
          statusCode: 404,
        ),
      );
      when(
        () => api.post<Map<String, dynamic>>(
          '/finance/operation-key/old-key/abandon',
          data: oldCommand,
        ),
      ).thenAnswer((_) async {
        if (outcome == 'NETWORK_ERROR') {
          throw const ApiFailure(kind: FailureKind.network, message: 'Offline');
        }
        return response({'status': outcome});
      });
      when(
        () => api.post<Map<String, dynamic>>(
          '/finance/proof',
          data: any(named: 'data'),
        ),
      ).thenAnswer((_) async => response({'proof': 'new-proof'}));
      when(
        () => api.postIdempotent<Map<String, dynamic>>(
          '/finance/operations',
          data: any(named: 'data'),
          key: any(named: 'key'),
        ),
      ).thenAnswer((call) async {
        expect(call.namedArguments[#key], isNot('old-key'));
        return response({'id': 'new-operation', 'status': 'SUCCEEDED'});
      });
      final repository = FinanceRepository(api, storage: storage);
      if (outcome == 'SUPERSEDED') {
        expect(
          (await repository.execute(newCommand, '1234'))['status'],
          'SUCCEEDED',
        );
      } else {
        await expectLater(
          repository.execute(newCommand, '1234'),
          throwsA(isA<ApiFailure>()),
        );
        expect((jsonDecode(pending) as Map<String, dynamic>)['key'], 'old-key');
        verifyNever(
          () => api.post<Map<String, dynamic>>(
            '/finance/proof',
            data: any(named: 'data'),
          ),
        );
      }
    });
  }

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
      expect(
        html,
        contains('frame-src https://proxy-iframe-main.sudoafrica.site '),
      );
      expect(html, isNot(contains('https://*.sudoafrica.site')));
      expect(html, isNot(contains('JavascriptChannel')));
    },
  );

  test('secure provider frames cannot navigate the app to other sites', () {
    const frame = 'https://proxy-iframe-main.sudoafrica.site/v1.1';
    expect(allowSecureCardNavigation(frame, isMainFrame: false), isTrue);
    expect(allowSecureCardNavigation(frame, isMainFrame: true), isFalse);
    for (final url in [
      'http://proxy-iframe-main.sudoafrica.site/v1.1',
      'https://proxy-iframe-main.sudoafrica.site.evil.example/v1.1',
      'https://other.sudoafrica.site/v1.1',
      'https://example.com',
    ]) {
      expect(allowSecureCardNavigation(url, isMainFrame: false), isFalse);
    }
    expect(allowSecureCardNavigation('about:blank', isMainFrame: true), isTrue);
  });

  testWidgets(
    'banking setup respects provider availability and exposes recovery activity',
    (tester) async {
      final api = MockApi(), storage = MockStorage();
      when(
        () => api.get<Map<String, dynamic>>(
          '/finance/overview',
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenAnswer(
        (_) async => response({
          'userId': 'user',
          'capabilities': {'configured': false},
          'customer': {'status': 'PENDING'},
        }),
      );
      when(
        () => api.get<List<dynamic>>(
          '/finance/operations',
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenAnswer(
        (_) async => response(<dynamic>[
          {
            'id': 'op',
            'kind': 'WITHDRAW',
            'status': 'UNKNOWN',
            'amount': '10.00',
            'fee': '1.00',
            'currency': 'NGN',
          },
        ]),
      );
      when(
        () => storage.read(key: any(named: 'key')),
      ).thenAnswer((_) async => null);
      await tester.pumpWidget(
        ownedFinance(
          MaterialApp(
            home: FinanceSetupScreen(
              repository: FinanceRepository(api, storage: storage),
            ),
          ),
          id: 'user',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('WITHDRAW · UNKNOWN'), findsOneWidget);
      final button = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Complete banking verification'),
      );
      expect(button.onPressed, isNull);
    },
  );
}

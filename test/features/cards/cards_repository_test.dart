import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/features/cards/data/card_models.dart';
import 'package:bonde/features/cards/data/cards_repository.dart';
import 'package:bonde/features/cards/data/create_card_models.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'cards_samples.dart';

class MockApi extends Mock implements ApiClient {}

Response<T> response<T>(T value) => Response(
  data: value,
  requestOptions: RequestOptions(path: '/'),
);
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late MockApi api;
  late CardsRepository repo;
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    api = MockApi();
    repo = CardsRepository(api);
    when(() => api.get<Map<String, dynamic>>('/finance/overview')).thenAnswer(
      (_) async => response({
        'userId': 'owner',
        'capabilities': {
          'currencies': {
            'NGN': {'issueFee': '2.50'},
          },
        },
      }),
    );
    when(
      () => api.get<Map<String, dynamic>>('/cards/card'),
    ).thenAnswer((_) async => response(sampleCard(id: 'card').toJson()));
    when(
      () => api.post<Map<String, dynamic>>(
        '/finance/quote',
        data: any(named: 'data'),
      ),
    ).thenAnswer((_) async => response({'total': '2.50'}));
    when(
      () => api.post<Map<String, dynamic>>(
        '/finance/proof',
        data: any(named: 'data'),
      ),
    ).thenAnswer((_) async => response({'proof': 'bound'}));
    when(
      () => api.postIdempotent<Map<String, dynamic>>(
        '/finance/operations',
        data: any(named: 'data'),
        key: any(named: 'key'),
      ),
    ).thenAnswer(
      (_) async => response({
        'id': 'operation',
        'status': 'SUCCEEDED',
        'cardId': 'card',
      }),
    );
  });
  test('uses the selected network fee in the quote and proof', () async {
    when(() => api.get<Map<String, dynamic>>('/finance/overview')).thenAnswer(
      (_) async => response({
        'userId': 'owner',
        'capabilities': {
          'currencies': {
            'NGN': {
              'issueFee': '1000.00',
              'programmes': [
                {'brand': 'Verve', 'issueFee': '1000.00'},
                {'brand': 'MasterCard', 'issueFee': '5.00'},
              ],
            },
          },
        },
      }),
    );
    await repo.createCard(
      const CreateCardRequest(brand: 'Verve'),
      passcode: '1234',
      quotedFee: '1000.00',
    );
    final payload =
        verify(
              () => api.post<Map<String, dynamic>>(
                '/finance/proof',
                data: captureAny(named: 'data'),
              ),
            ).captured.single
            as Map;
    expect((payload['command'] as Map)['brand'], 'Verve');
    expect((payload['command'] as Map)['fee'], '1000.00');
  });

  test('rejects a removed network before requesting a proof', () async {
    await expectLater(
      repo.createCard(const CreateCardRequest(brand: 'Visa'), passcode: '1234'),
      throwsA(isA<Exception>()),
    );
    verifyNever(
      () => api.post<Map<String, dynamic>>(
        '/finance/proof',
        data: any(named: 'data'),
      ),
    );
  });

  test(
    'issues through one complete rule command and the provider fee',
    () async {
      await repo.createCard(
        const CreateCardRequest(
          nickname: 'Travel',
          ruleType: CardLockType.selfDestruct,
          configuration: {
            'config': {'usageLimit': 1},
          },
        ),
        passcode: '1234',
      );
      final command =
          verify(
                () => api.post<Map<String, dynamic>>(
                  '/finance/quote',
                  data: captureAny(named: 'data'),
                ),
              ).captured.single
              as Map;
      expect(command, containsPair('kind', 'ISSUE'));
      expect(command['fee'], '2.50');
      expect(command['amount'], '0.00');
      expect(command['rules'], {'type': 'SELF_DESTRUCT', 'usageLimit': 1});
      verifyNever(
        () =>
            api.post<Map<String, dynamic>>('/cards', data: any(named: 'data')),
      );
    },
  );
  test(
    'card lifecycle requires an operation bound to its currency and owner card',
    () async {
      await repo.pause('card', passcode: '1234');
      final payload =
          verify(
                () => api.post<Map<String, dynamic>>(
                  '/finance/proof',
                  data: captureAny(named: 'data'),
                ),
              ).captured.single
              as Map;
      expect(payload['passcode'], '1234');
      expect(payload['command'], containsPair('cardId', 'card'));
      expect((payload['command'] as Map)['kind'], 'PAUSE');
    },
  );
  test(
    'normal retirement has no fabricated provider cancellation reason',
    () async {
      await repo.retire('card', passcode: '1234');
      final payload =
          verify(
                () => api.post<Map<String, dynamic>>(
                  '/finance/proof',
                  data: captureAny(named: 'data'),
                ),
              ).captured.single
              as Map;
      expect((payload['command'] as Map)['kind'], 'RETIRE');
      expect(
        (payload['command'] as Map).containsKey('cancellationReason'),
        isFalse,
      );
    },
  );
  test(
    'merchant selections retain opaque identities without any name lookup',
    () async {
      await repo.createCard(
        const CreateCardRequest(
          ruleType: CardLockType.merchant,
          configuration: {
            'merchants': ['catalog:verified:2'],
            'config': <String, dynamic>{},
          },
        ),
        passcode: '1234',
      );
      final command =
          verify(
                () => api.post<Map<String, dynamic>>(
                  '/finance/quote',
                  data: captureAny(named: 'data'),
                ),
              ).captured.single
              as Map;
      expect((command['rules'] as Map)['merchantSelections'], [
        'catalog:verified:2',
      ]);
      expect((command['rules'] as Map).containsKey('merchantIds'), isFalse);
    },
  );
}

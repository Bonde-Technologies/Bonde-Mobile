import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:bonde/core/config/app_config.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/network/dio_provider.dart';
import 'package:bonde/core/storage/token_storage.dart';
import 'package:bonde/features/cards/data/cards_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Tokens extends Mock implements TokenStorage {}

class _Adapter implements HttpClientAdapter {
  RequestOptions? request;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    request = options;
    return ResponseBody.fromString(
      jsonEncode({'cardNumber': '4242424242424242', 'cvv': '123'}),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test(
    'credential requests use the API prefix and auth without logging credentials',
    () async {
      final tokens = _Tokens();
      when(tokens.readAccessToken).thenAnswer((_) async => 'test-access-token');
      final provider = DioProvider(
        config: const AppConfig(
          apiBaseUrl: 'https://example.test/api',
          supabaseUrl: '',
          socketUrl: '',
          flavor: AppFlavor.dev,
          appName: 'Bonde',
        ),
        tokenStorage: tokens,
      );
      final adapter = _Adapter();
      provider.apiDio.httpClientAdapter = adapter;
      final logs = <String>[];
      await runZoned(
        () async {
          final credentials = await CardsRepository(
            ApiClient(provider),
          ).credentials('card_1');
          expect(credentials.cardNumber, '4242424242424242');
          expect(credentials.cvv, '123');
        },
        zoneSpecification: ZoneSpecification(
          print: (_, _, _, message) => logs.add(message),
        ),
      );
      expect(
        adapter.request!.uri.toString(),
        'https://example.test/api/cards/card_1/credentials',
      );
      expect(
        adapter.request!.headers['Authorization'],
        'Bearer test-access-token',
      );
      expect(logs, isEmpty);
      provider.apiDio.close();
    },
  );
}

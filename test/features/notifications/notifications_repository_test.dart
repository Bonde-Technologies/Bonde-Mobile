import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/features/notifications/data/notifications_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Api extends Mock implements ApiClient {}

void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);
  for (final entry in {
    TargetPlatform.android: 'ANDROID',
    TargetPlatform.iOS: 'IOS',
  }.entries) {
    test('push registration matches the ${entry.value} API enum', () async {
      debugDefaultTargetPlatformOverride = entry.key;
      final api = _Api();
      when(() => api.post<void>(any(), data: any(named: 'data'))).thenAnswer(
        (_) async => Response<void>(requestOptions: RequestOptions()),
      );
      await NotificationsRepository(api).registerDevice('device-token');
      verify(
        () => api.post<void>(
          '/notifications/devices',
          data: {'token': 'device-token', 'platform': entry.value},
        ),
      ).called(1);
    });
  }
  test('unsupported platforms do not send an invalid API platform', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    final api = _Api();
    await NotificationsRepository(api).registerDevice('device-token');
    verifyNever(() => api.post<void>(any(), data: any(named: 'data')));
  });
}

import 'dart:async';

import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/network/dio_provider.dart';
import 'package:bonde/core/services/app_processing.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Provider extends Mock implements DioProvider {}

class _Dio extends Mock implements Dio {}

void main() {
  test(
    'API work stays visible across concurrency, failures and cancellation',
    () async {
      final provider = _Provider();
      final dio = _Dio();
      when(() => provider.apiDio).thenReturn(dio);
      final first = Completer<Response<dynamic>>();
      final second = Completer<Response<dynamic>>();
      when(
        () => dio.get<dynamic>(
          '/first',
          queryParameters: null,
          cancelToken: null,
        ),
      ).thenAnswer((_) => first.future);
      when(
        () => dio.post<dynamic>(
          '/second',
          data: null,
          queryParameters: null,
          cancelToken: null,
        ),
      ).thenAnswer((_) => second.future);
      final client = ApiClient(provider);
      final a = client.get<dynamic>('/first');
      // A destination's read request must leave its skeleton visible.
      expect(AppProcessing.instance.isProcessing, isFalse);
      final b = client.post<dynamic>('/second');
      expect(AppProcessing.instance.isProcessing, isTrue);
      final failed = expectLater(a, throwsA(isA<ApiFailure>()));
      first.completeError(
        DioException(
          requestOptions: RequestOptions(path: '/first'),
          type: DioExceptionType.connectionTimeout,
        ),
      );
      await failed;
      expect(AppProcessing.instance.isProcessing, isTrue);
      final cancelled = expectLater(b, throwsA(isA<ApiFailure>()));
      second.completeError(
        DioException(
          requestOptions: RequestOptions(path: '/second'),
          type: DioExceptionType.cancel,
        ),
      );
      await cancelled;
      expect(AppProcessing.instance.isProcessing, isFalse);
    },
  );
}

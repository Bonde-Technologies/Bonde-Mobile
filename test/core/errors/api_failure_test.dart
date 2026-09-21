import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  DioException exception(
    DioExceptionType type, {
    int? statusCode,
    Map<String, dynamic>? data,
  }) => DioException(
    type: type,
    response: Response<dynamic>(
      statusCode: statusCode,
      data: data,
      requestOptions: RequestOptions(path: '/test'),
    ),
    requestOptions: RequestOptions(path: '/test'),
  );

  group('mapDioError', () {
    test('classifies connection errors as network', () {
      final failure = mapDioError(
        exception(DioExceptionType.connectionError, statusCode: null),
      );
      expect(failure.kind, FailureKind.network);
      expect(failure, isA<ApiFailure>());
    });

    test('classifies 401 as unauthorized', () {
      final failure = mapDioError(
        exception(DioExceptionType.badResponse, statusCode: 401),
      );
      expect(failure.kind, FailureKind.unauthorized);
    });

    test('classifies 500 as server', () {
      final failure = mapDioError(
        exception(DioExceptionType.badResponse, statusCode: 500),
      );
      expect(failure.kind, FailureKind.server);
    });

    test('classifies 422 as validation', () {
      final failure = mapDioError(
        exception(DioExceptionType.badResponse, statusCode: 422),
      );
      expect(failure.kind, FailureKind.validation);
    });

    test('prefers server-provided message', () {
      final failure = mapDioError(
        exception(
          DioExceptionType.badResponse,
          statusCode: 422,
          data: {'message': 'OTP expired'},
        ),
      );
      expect(failure.message, 'OTP expired');
    });

    test('joins array messages', () {
      final failure = mapDioError(
        exception(
          DioExceptionType.badResponse,
          statusCode: 422,
          data: {
            'message': <String>['OTP expired', 'Try again'],
          },
        ),
      );
      expect(failure.message, 'OTP expired, Try again');
    });

    test('falls back to kind default message', () {
      final failure = mapDioError(
        exception(DioExceptionType.badResponse, statusCode: 422),
      );
      expect(failure.message, FailureKind.validation.defaultMessage);
    });
  });
}

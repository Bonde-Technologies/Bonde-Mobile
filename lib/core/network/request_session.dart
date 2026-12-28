import 'package:dio/dio.dart';

const requestSessionEpoch = 'bonde.request.sessionEpoch';

void checkRequestSession(RequestOptions request, Object? Function()? epoch) {
  if (epoch != null &&
      request.extra.containsKey(requestSessionEpoch) &&
      request.extra[requestSessionEpoch] != epoch()) {
    throw DioException(
      requestOptions: request,
      type: DioExceptionType.cancel,
      message: 'The originating session changed.',
    );
  }
}

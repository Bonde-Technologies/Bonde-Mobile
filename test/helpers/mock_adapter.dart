import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// A [HttpClientAdapter] that answers from a script instead of the network.
///
/// Every request is recorded so tests can assert on what the interceptors
/// actually put on the wire, and [onRequest] lets a test change the reply
/// based on the request — needed to model "first call 401, then succeeds".
class MockAdapter implements HttpClientAdapter {
  MockAdapter(this.onRequest);

  /// Answers a single request. Receives the fully-built [RequestOptions], so
  /// interceptors have already run and headers are observable.
  final ResponseBody Function(RequestOptions options) onRequest;

  final List<RequestOptions> requests = <RequestOptions>[];

  bool closed = false;

  RequestOptions get lastRequest => requests.last;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return onRequest(options);
  }

  @override
  void close({bool force = false}) => closed = true;
}

/// Builds a JSON [ResponseBody] for use as a [MockAdapter] reply.
ResponseBody jsonResponse(
  Object? data, {
  int statusCode = 200,
  Map<String, List<String>>? headers,
}) => ResponseBody.fromString(
  jsonEncode(data),
  statusCode,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
    ...?headers,
  },
);

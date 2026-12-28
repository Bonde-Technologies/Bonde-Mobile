import 'package:dio/dio.dart';

import '../../core/network/api_client.dart';

/// Scoped, cancelable calls for the existing BVN banking consent journey.
class KycEntryRepository {
  KycEntryRepository(this.api);
  final ApiClient api;

  Future<Map<String, dynamic>> overview(CancelToken cancel) async =>
      (await api.get<Map<String, dynamic>>(
        '/finance/overview',
        cancelToken: cancel,
      )).data!;
  Future<Map<String, dynamic>> profile(CancelToken cancel) async =>
      (await api.get<Map<String, dynamic>>(
        '/profile',
        cancelToken: cancel,
      )).data!;
  Future<Map<String, dynamic>> consent(CancelToken cancel) async =>
      (await api.get<Map<String, dynamic>>(
        '/finance/identity/bank/consent',
        cancelToken: cancel,
      )).data!;
  Future<void> updatePhone(String phone, CancelToken cancel) async {
    await api.patch<void>(
      '/profile',
      data: {'phone': phone},
      cancelToken: cancel,
      showProcessing: false,
    );
  }

  Future<Map<String, dynamic>> start(
    Map<String, dynamic> body,
    CancelToken cancel,
  ) async => (await api.post<Map<String, dynamic>>(
    '/finance/identity/bank/flutterwave',
    data: body,
    cancelToken: cancel,
    showProcessing: false,
  )).data!;
  Future<void> reconcile(CancelToken cancel) async {
    await api.post<void>(
      '/finance/identity/reconcile',
      data: <String, dynamic>{},
      cancelToken: cancel,
      showProcessing: false,
    );
  }
}

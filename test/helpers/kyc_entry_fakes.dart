import 'dart:async';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/features/finance/kyc_entry_repository.dart';
import 'package:dio/dio.dart';
import 'package:mocktail/mocktail.dart';

class KycApiMock extends Mock implements ApiClient {}

class KycFixture extends KycEntryRepository {
  KycFixture() : super(KycApiMock());
  String owner = 'entry-test', status = 'PENDING';
  bool configured = true,
      failLoad = false,
      failConsent = false,
      completeOnRefresh = false;
  String? consentUrl =
      'https://nibss-bvn-consent-management.myflutterwave.com/cms/fixture';
  Object? startError;
  Map<String, dynamic>? overviewResult,
      consentResult,
      startResult,
      profileResult;
  Completer<void>? loadGate, profileGate, phoneGate, startGate;
  int loads = 0, profiles = 0, starts = 0, reconciles = 0, phones = 0;
  CancelToken? lastCancel;
  final bodies = <Map<String, dynamic>>[];
  @override
  Future<Map<String, dynamic>> overview(CancelToken cancel) async {
    loads++;
    lastCancel = cancel;
    await loadGate?.future;
    if (failLoad) throw StateError('Controlled load error');
    return overviewResult ??
        {
          'userId': owner,
          'capabilities': {
            'bankingProvider': 'flutterwave',
            'bankingConfigured': configured,
          },
          'customer': {'bankStatus': status},
        };
  }

  @override
  Future<Map<String, dynamic>> profile(CancelToken cancel) async {
    profiles++;
    lastCancel = cancel;
    await profileGate?.future;
    return profileResult ??
        {'id': owner, 'emailVerified': true, 'phone': '+2348000000001'};
  }

  @override
  Future<Map<String, dynamic>> consent(CancelToken cancel) async {
    lastCancel = cancel;
    if (failConsent) throw StateError('Controlled consent error');
    return consentResult ??
        {'processing': true, if (consentUrl != null) 'consentUrl': consentUrl};
  }

  @override
  Future<void> updatePhone(String phone, CancelToken cancel) async {
    phones++;
    lastCancel = cancel;
    await phoneGate?.future;
  }

  @override
  Future<Map<String, dynamic>> start(
    Map<String, dynamic> body,
    CancelToken cancel,
  ) async {
    starts++;
    lastCancel = cancel;
    bodies.add(Map.of(body));
    await startGate?.future;
    if (startError != null) throw startError!;
    status = 'PROCESSING';
    return startResult ??
        {'processing': true, if (consentUrl != null) 'consentUrl': consentUrl};
  }

  @override
  Future<void> reconcile(CancelToken cancel) async {
    reconciles++;
    lastCancel = cancel;
    if (completeOnRefresh) status = 'READY';
  }
}

const kycRejected = ApiFailure(
  kind: FailureKind.validation,
  statusCode: 400,
  message: 'Controlled rejection',
);
const kycTimeout = ApiFailure(
  kind: FailureKind.timeout,
  message: 'Controlled uncertain transport',
);

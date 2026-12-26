import 'dart:async';

import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/features/finance/finance_repository.dart';

import 'kyc_entry_fakes.dart';

class LegacyFinanceFixture extends FinanceRepository {
  LegacyFinanceFixture() : super(KycApiMock());
  String owner = 'owner', bankStatus = 'PENDING', sudoStatus = 'PENDING';
  bool configured = true,
      bankingConfigured = true,
      failLoad = false,
      readyOnRefresh = false;
  Object? startError;
  Map<String, dynamic>? overviewResult, profileResult;
  Completer<void>? profileGate, phoneGate, startGate, loadGate;
  FinanceRequestScope? scope;
  int loads = 0,
      profiles = 0,
      phones = 0,
      starts = 0,
      cardStarts = 0,
      reconciles = 0,
      executions = 0;
  final bodies = <Map<String, dynamic>>[];
  @override
  void bindHandoff(FinanceRequestScope value) {
    super.bindHandoff(value);
    scope = value;
  }

  @override
  Future<Map<String, dynamic>> overview() async {
    loads++;
    await loadGate?.future;
    if (failLoad) {
      throw const ApiFailure(
        kind: FailureKind.network,
        message: 'Controlled offline status',
      );
    }
    return overviewResult ??
        {
          'userId': owner,
          'capabilities': {
            'bankingProvider': 'flutterwave',
            'bankingConfigured': bankingConfigured,
            'configured': configured,
          },
          'customer': {
            'bankStatus': bankStatus,
            'sudoStatus': sudoStatus,
            'status': bankStatus == 'READY' && sudoStatus == 'READY'
                ? 'READY'
                : 'PENDING',
          },
        };
  }

  @override
  Future<Map<String, dynamic>> profile() async {
    profiles++;
    await profileGate?.future;
    return profileResult ??
        {'id': owner, 'emailVerified': true, 'phone': '+2348000000001'};
  }

  @override
  Future<void> updatePhone(String phone) async {
    phones++;
    await phoneGate?.future;
  }

  @override
  Future<Map<String, dynamic>> bankConsent() async => {
    'processing': true,
    'consentUrl': 'https://myflutterwave.com/fixture',
  };
  @override
  Future<List<Map<String, dynamic>>> list(String resource) async => [];
  @override
  Future<Map<String, dynamic>?> pending() async => null;
  @override
  Future<Map<String, dynamic>> post(
    String resource,
    Map<String, dynamic> body,
  ) async {
    if (resource == 'identity/reconcile') {
      reconciles++;
      if (readyOnRefresh) bankStatus = 'READY';
      return {'reconciled': readyOnRefresh};
    }
    bodies.add(Map.of(body));
    if (resource == 'identity/cardholder') {
      cardStarts++;
    } else {
      starts++;
    }
    await startGate?.future;
    if (startError != null) throw startError!;
    if (resource == 'identity/cardholder') {
      sudoStatus = 'READY';
      return {'completed': true};
    }
    bankStatus = 'PROCESSING';
    return {
      'processing': true,
      'consentUrl': 'https://myflutterwave.com/fixture',
    };
  }

  @override
  Future<Map<String, dynamic>> execute(
    Map<String, dynamic> command,
    String passcode,
  ) async {
    executions++;
    return {'status': 'PENDING'};
  }
}

// Isolated capability/error fixtures: no OS authentication or network calls.
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:dio/dio.dart';
import 'package:mocktail/mocktail.dart';

class SyntheticBiometrics
    implements BiometricService, DetailedBiometricService {
  SyntheticBiometrics(this.scenario);
  String scenario;
  int prompts = 0, writes = 0, checks = 0;
  @override
  Future<BiometricCapability> checkCapability() async {
    checks++;
    return switch (scenario) {
      'no-hardware' => const BiometricCapability(
        issue: BiometricIssue.noHardware,
      ),
      'not-ready' => const BiometricCapability(issue: BiometricIssue.notReady),
      'not-enrolled' => const BiometricCapability(
        issue: BiometricIssue.notEnrolled,
      ),
      'unavailable' => const BiometricCapability(
        issue: BiometricIssue.unavailable,
      ),
      'face' => const BiometricCapability(modalities: {BiometricModality.face}),
      'fingerprint' => const BiometricCapability(
        modalities: {BiometricModality.fingerprint},
      ),
      'both' => const BiometricCapability(
        modalities: {BiometricModality.face, BiometricModality.fingerprint},
      ),
      _ => const BiometricCapability(modalities: {BiometricModality.device}),
    };
  }

  @override
  Future<BiometricOutcome> verify({required String reason}) async {
    prompts++;
    return switch (scenario) {
      'canceled' => const BiometricOutcome.failure(BiometricIssue.canceled),
      'temporary-lockout' => const BiometricOutcome.failure(
        BiometricIssue.temporaryLockout,
      ),
      'locked-out' => const BiometricOutcome.failure(BiometricIssue.lockedOut),
      'busy' => const BiometricOutcome.failure(BiometricIssue.busy),
      'not-recognized' => const BiometricOutcome.failure(
        BiometricIssue.notRecognized,
      ),
      _ => const BiometricOutcome.success(),
    };
  }

  @override
  Future<bool> isBiometricAvailable() async => (await checkCapability()).ready;
  @override
  Future<bool> authenticate({required String reason}) async =>
      (await verify(reason: reason)).succeeded;
  @override
  Future<bool> isBiometricEnabled() async => false;
  @override
  Future<void> setBiometricEnabled(bool enabled) async {
    writes++;
  }
}

class SyntheticApi extends Mock implements ApiClient {
  int posts = 0;
  Object? payload;
  @override
  Future<Response<T>> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
    bool showProcessing = true,
  }) async {
    posts++;
    payload = data;
    return Response<T>(
      requestOptions: RequestOptions(path: path),
      data: <String, dynamic>{'status': 'ok'} as T,
      statusCode: 200,
    );
  }
}

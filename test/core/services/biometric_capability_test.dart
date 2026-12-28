import 'package:bonde/core/services/app_processing.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';

class PlatformAuth extends LocalAuthentication {
  bool hardware = true, supported = true, granted = true;
  Object? error, capabilityError;
  List<BiometricType> enrolled = [BiometricType.face];
  @override
  Future<bool> get canCheckBiometrics async {
    if (capabilityError != null) throw capabilityError!;
    return hardware;
  }

  @override
  Future<bool> isDeviceSupported() async => supported;
  @override
  Future<List<BiometricType>> getAvailableBiometrics() async => enrolled;
  @override
  Future<bool> authenticate({
    required String localizedReason,
    Iterable<dynamic> authMessages = const [],
    bool biometricOnly = false,
    bool sensitiveTransaction = true,
    bool persistAcrossBackgrounding = false,
  }) async {
    expect(biometricOnly, isTrue);
    if (error != null) throw error!;
    return granted;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late PlatformAuth auth;
  late LocalAuthBiometricService service;
  setUp(() {
    auth = PlatformAuth();
    service = LocalAuthBiometricService.withAuthentication(
      const FlutterSecureStorage(),
      auth,
    );
  });
  test(
    'ambiguous probes avoid claiming absent hardware or enrollment',
    () async {
      auth.hardware = false;
      expect(
        (await service.checkCapability()).issue,
        BiometricIssue.unavailable,
      );
      auth.hardware = true;
      auth.enrolled = [];
      expect((await service.checkCapability()).issue, BiometricIssue.notReady);
      auth.enrolled = [BiometricType.face];
      expect((await service.checkCapability()).modalities, {
        BiometricModality.face,
      });
      auth.enrolled = [BiometricType.fingerprint];
      expect((await service.checkCapability()).modalities, {
        BiometricModality.fingerprint,
      });
      auth.supported = false;
      expect(
        (await service.checkCapability()).issue,
        BiometricIssue.unavailable,
      );
    },
  );
  test(
    'definite capability errors retain hardware and enrollment diagnoses',
    () async {
      auth.capabilityError = const LocalAuthException(
        code: LocalAuthExceptionCode.noBiometricHardware,
      );
      expect(
        (await service.checkCapability()).issue,
        BiometricIssue.noHardware,
      );
      auth.capabilityError = const LocalAuthException(
        code: LocalAuthExceptionCode.noBiometricsEnrolled,
      );
      expect(
        (await service.checkCapability()).issue,
        BiometricIssue.notEnrolled,
      );
    },
  );
  for (final type in [
    BiometricType.strong,
    BiometricType.weak,
    BiometricType.iris,
  ]) {
    test('$type never implies face or fingerprint', () async {
      auth.enrolled = [type, BiometricType.face];
      expect((await service.checkCapability()).modalities, {
        BiometricModality.device,
      });
    });
  }
  final cases = {
    LocalAuthExceptionCode.noBiometricHardware: BiometricIssue.noHardware,
    LocalAuthExceptionCode.noBiometricsEnrolled: BiometricIssue.notEnrolled,
    LocalAuthExceptionCode.noCredentialsSet: BiometricIssue.notEnrolled,
    LocalAuthExceptionCode.userCanceled: BiometricIssue.canceled,
    LocalAuthExceptionCode.systemCanceled: BiometricIssue.canceled,
    LocalAuthExceptionCode.userRequestedFallback: BiometricIssue.canceled,
    LocalAuthExceptionCode.temporaryLockout: BiometricIssue.temporaryLockout,
    LocalAuthExceptionCode.biometricLockout: BiometricIssue.lockedOut,
    LocalAuthExceptionCode.authInProgress: BiometricIssue.busy,
    LocalAuthExceptionCode.biometricHardwareTemporarilyUnavailable:
        BiometricIssue.unavailable,
    LocalAuthExceptionCode.deviceError: BiometricIssue.unavailable,
    LocalAuthExceptionCode.uiUnavailable: BiometricIssue.unavailable,
    LocalAuthExceptionCode.timeout: BiometricIssue.unavailable,
    LocalAuthExceptionCode.unknownError: BiometricIssue.unavailable,
  };
  for (final entry in cases.entries) {
    test(
      '${entry.key} preserves its outcome and releases global prompt state',
      () async {
        auth.error = LocalAuthException(code: entry.key);
        expect((await service.verify(reason: 'Test')).issue, entry.value);
        expect(await service.authenticate(reason: 'Legacy'), isFalse);
        expect(BiometricService.isAuthenticating, isFalse);
        expect(AppProcessing.instance.isProcessing, isFalse);
        auth.error = null;
        expect((await service.verify(reason: 'Retry')).succeeded, isTrue);
      },
    );
  }
  test('unconfirmed response is not success', () async {
    auth.granted = false;
    expect(
      (await service.verify(reason: 'Test')).issue,
      BiometricIssue.notRecognized,
    );
  });
}

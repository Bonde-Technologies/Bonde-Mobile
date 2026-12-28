import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/services/biometric_enrollment_recovery.dart';
import 'package:bonde/core/services/biometric_service.dart';

class MemoryEnrollmentStore implements BiometricEnrollmentStore {
  String? value;
  bool failWrite = false, failClear = false;
  int writes = 0;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String raw) async {
    writes++;
    if (failWrite) throw StateError('Journal unavailable');
    value = raw;
  }

  @override
  Future<void> clear() async {
    if (failClear) throw StateError('Journal cleanup failed');
    value = null;
  }
}

BiometricEnrollmentRecovery testEnrollment(
  BiometricService service,
  ApiClient api, {
  MemoryEnrollmentStore? store,
  BiometricEnrollmentLease Function()? lease,
  Duration reportTimeout = const Duration(seconds: 20),
}) => BiometricEnrollmentRecovery(
  service: service,
  api: api,
  store: store ?? MemoryEnrollmentStore(),
  lease: lease ?? () => BiometricEnrollmentLease('test-account', () => true),
  reportTimeout: reportTimeout,
);

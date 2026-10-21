import 'biometric_service.dart';
import 'profile_preferences.dart';

/// Optional device confirmation complements server-side payment authorization.
Future<bool> confirmBiometricApproval(
  BiometricService Function() resolve,
) async {
  if (ProfilePreferences.instance.value['biometricApprovals'] != true) {
    return true;
  }
  final service = resolve();
  if (!await service.isBiometricAvailable()) return false;
  return service.authenticate(reason: 'Confirm this transaction');
}

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../core/di/di.dart';
import '../../../core/models/session_state.dart';
import '../../../core/network/api_client.dart';
import '../../../core/services/biometric_enrollment_recovery.dart';
import '../../../core/services/biometric_service.dart';
import '../../auth/presentation/session_cubit.dart';

BiometricEnrollmentRecovery enrollmentFor(
  BuildContext context,
  BiometricService service,
  ApiClient api,
) {
  final session = context.read<SessionCubit>();
  final state = session.state;
  final revision = session.enrollmentRevision;
  final id = state is SessionAuthenticated ? state.user?.id : null;
  bool valid() {
    final current = session.state;
    return !session.isClosed &&
        revision == session.enrollmentRevision &&
        id != null &&
        current is SessionAuthenticated &&
        current.user?.id == id &&
        current.passcodeSet == true &&
        current.passcodeUnlocked;
  }

  return BiometricEnrollmentRecovery(
    service: service,
    api: api,
    store: SecureBiometricEnrollmentStore(getIt<FlutterSecureStorage>()),
    // Capture before native auth. A success from an older account/unlock
    // cannot obtain a new lease by completing after a session transition.
    lease: () => BiometricEnrollmentLease(
      id ?? '',
      valid,
      revoked: session.stream.where((_) => !valid()).map((_) {}),
    ),
  );
}

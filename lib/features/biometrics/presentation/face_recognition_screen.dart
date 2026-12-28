import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/services/biometric_enrollment_recovery.dart';
import '../../../core/services/biometric_service.dart';
import 'widgets/biometric_scan_screen.dart';

export 'widgets/biometric_scan_screen.dart' show CircularProgressArcPainter;

/// FaceRecognitionScreen uses the shared scan UI and guarded OS-confirmed enrollment flow.
class FaceRecognitionScreen extends StatelessWidget {
  const FaceRecognitionScreen({
    super.key,
    this.biometricService,
    this.apiClient,
    this.enrollment,
  });
  final BiometricService? biometricService;
  final ApiClient? apiClient;
  final BiometricEnrollmentRecovery? enrollment;
  @override
  Widget build(BuildContext context) => BiometricScanScreen(
    method: BiometricScanMethod.face,
    biometricService: biometricService,
    apiClient: apiClient,
    enrollment: enrollment,
  );
}

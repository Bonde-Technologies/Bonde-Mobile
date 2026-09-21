import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/endpoints.dart';
import '../../../core/di/di.dart';
import '../../../core/network/api_client.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/services/biometric_service.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/bonde_scaffold.dart';
import '../../../core/widgets/bonde_screen_background.dart';
import 'widgets/biometric_result_bottom_sheet.dart';

/// Danger red for failed biometric outcomes (from the design).
const Color _kBiometricDanger = Color(0xFFE53935);

/// Face-recognition scan screen: animates the scanning arc, then runs the OS
/// face prompt. On acceptance the device is enrolled locally and reported to
/// the server before navigating to the shell.
///
/// Reached from the biometrics enrollment screen when Face Recognition is
/// selected + Continue.
class FaceRecognitionScreen extends StatefulWidget {
  const FaceRecognitionScreen({
    super.key,
    this.biometricService,
    this.apiClient,
  });

  /// Optional pre-built services; defaults to the service locator. Injected in
  /// tests.
  final BiometricService? biometricService;
  final ApiClient? apiClient;

  @override
  State<FaceRecognitionScreen> createState() => _FaceRecognitionScreenState();
}

enum _ScanPhase { idle, scanning, authenticating, success, failure }

class _FaceRecognitionScreenState extends State<FaceRecognitionScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  late final BiometricService _biometricService;
  late final ApiClient _apiClient;

  _ScanPhase _phase = _ScanPhase.idle;

  @override
  void initState() {
    super.initState();
    _biometricService = widget.biometricService ?? getIt<BiometricService>();
    _apiClient = widget.apiClient ?? getIt<ApiClient>();

    _controller =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 2800),
        )..addStatusListener((status) {
          if (status == AnimationStatus.completed) {
            unawaited(_enroll());
          }
        });

    _startScan();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _startScan() {
    if (!mounted) return;
    setState(() => _phase = _ScanPhase.scanning);
    _controller.forward(from: 0);
  }

  /// Runs the OS face prompt, then persists enrollment locally, reports the
  /// device to the server and presents the result sheet.
  Future<void> _enroll() async {
    if (_phase == _ScanPhase.authenticating) return;
    setState(() => _phase = _ScanPhase.authenticating);

    final bool available = await _biometricService.isBiometricAvailable();
    if (!mounted) return;
    if (!available) {
      unawaited(_presentResult(isSuccess: false));
      return;
    }

    final bool granted = await _biometricService.authenticate(
      reason: 'Scan your face to enable biometric sign-in on Bonde.',
    );
    if (!mounted) return;

    if (!granted) {
      unawaited(_presentResult(isSuccess: false));
      return;
    }

    await _biometricService.setBiometricEnabled(true);
    unawaited(_registerDevice());
    if (!mounted) return;
    unawaited(_presentResult(isSuccess: true));
  }

  /// Best-effort server-side device enrolment. Failures are non-fatal: the
  /// local enrollment already succeeded.
  Future<void> _registerDevice() async {
    try {
      await _apiClient.post<dynamic>(
        Endpoints.biometricDevices,
        data: <String, dynamic>{'biometricType': 'FACE'},
      );
    } on Exception {
      // Ignored — local enrollment stands.
    }
  }

  Future<void> _presentResult({required bool isSuccess}) async {
    setState(
      () => _phase = isSuccess ? _ScanPhase.success : _ScanPhase.failure,
    );

    if (!isSuccess) {
      await BiometricResultBottomSheet.show(
        context,
        isSuccess: false,
        onPrimaryAction: _startScan,
      );
      return;
    }

    await BiometricResultBottomSheet.show(
      context,
      isSuccess: true,
      onPrimaryAction: () {},
    );
    // However the sheet is closed, a successful enrollment proceeds to the
    // shell.
    if (!mounted) return;
    context.go(AppRoutes.home);
  }

  void _onViewportTap() {
    if (_phase == _ScanPhase.idle || _phase == _ScanPhase.failure) {
      _startScan();
    }
  }

  bool get _showResultRing =>
      _phase == _ScanPhase.success || _phase == _ScanPhase.failure;

  Color get _resultColor =>
      _phase == _ScanPhase.success ? Brand.success : _kBiometricDanger;

  String get _instructionText => switch (_phase) {
    _ScanPhase.success => 'Facial verification successful',
    _ScanPhase.failure =>
      'Facial verification failed. Tap the circle to try again.',
    _ => 'Scanning facial coordinates. Keep head inside the guide brackets.',
  };

  @override
  Widget build(BuildContext context) => BondeScaffold(
    showBack: false,
    background: const BondeBlurBackground(),
    body: LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: context.dsW(24)),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: IntrinsicHeight(
            child: Column(
              children: <Widget>[
                SizedBox(height: context.dsH(12)),
                Align(
                  alignment: Alignment.centerLeft,
                  child: GestureDetector(
                    onTap: () => context.pop(),
                    child: Container(
                      padding: EdgeInsets.all(context.dsW(10)),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(context.dsR(12)),
                      ),
                      child: Icon(
                        Icons.arrow_back_ios_new,
                        size: context.dsW(16),
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: context.dsH(32)),
                Text(
                  'Face Recognition',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: context.dsSp(26),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: context.dsH(12)),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: context.dsW(16)),
                  child: Text(
                    'Please look directly into the camera and keep your device steady.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: context.dsSp(14),
                      height: 1.4,
                    ),
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _onViewportTap,
                  child: SizedBox(
                    width: context.dsW(280),
                    height: context.dsW(280),
                    child: Stack(
                      alignment: Alignment.center,
                      children: <Widget>[
                        ClipOval(
                          child: Container(
                            width: context.dsW(250),
                            height: context.dsW(250),
                            color: const Color(0xFF1E1E1E),
                            child: Image.asset(
                              'assets/icons/biometrics/person.png',
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Icon(
                                Icons.person,
                                size: context.dsW(120),
                                color: Colors.white24,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: context.dsW(270),
                          height: context.dsW(270),
                          child: AnimatedBuilder(
                            animation: _controller,
                            builder: (context, _) {
                              final double progress = _showResultRing
                                  ? 1.0
                                  : _phase == _ScanPhase.idle
                                  ? 0
                                  : _controller.value;
                              final Color ringColor = _showResultRing
                                  ? _resultColor
                                  : Brand.primary;
                              return CustomPaint(
                                painter: CircularProgressArcPainter(
                                  progress: progress,
                                  arcColor: ringColor,
                                  trackColor: _showResultRing
                                      ? _resultColor
                                      : const Color(0xFF2B1A16),
                                  strokeWidth: context.dsR(4.5),
                                ),
                              );
                            },
                          ),
                        ),
                        if (_showResultRing) ...<Widget>[
                          IgnorePointer(
                            child: Container(
                              width: context.dsW(250),
                              height: context.dsW(250),
                              decoration: const ShapeDecoration(
                                shape: CircleBorder(),
                                color: Colors.black45,
                              ),
                            ),
                          ),
                          Container(
                            width: context.dsW(56),
                            height: context.dsW(56),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _resultColor,
                            ),
                            child: Icon(
                              _phase == _ScanPhase.success
                                  ? Icons.check
                                  : Icons.close,
                              size: context.dsW(32),
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: context.dsW(24)),
                  child: Text(
                    _instructionText,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white60,
                      fontSize: context.dsSp(14),
                      height: 1.4,
                    ),
                  ),
                ),
                SizedBox(height: context.dsH(48)),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Paints the orange scanning progress arc around the face viewport.
class CircularProgressArcPainter extends CustomPainter {
  CircularProgressArcPainter({
    required this.progress,
    required this.arcColor,
    required this.trackColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color arcColor;
  final Color trackColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = (size.width - strokeWidth) / 2;

    final Paint trackPaint = Paint()
      ..color = trackColor
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    canvas.drawCircle(center, radius, trackPaint);

    final Paint arcPaint = Paint()
      ..color = arcColor
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // Start angle positioned at top-right (-pi / 4).
    const double startAngle = -math.pi / 4;
    final double sweepAngle = 2 * math.pi * progress;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CircularProgressArcPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.arcColor != arcColor ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.strokeWidth != strokeWidth;
}

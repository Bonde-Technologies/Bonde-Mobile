import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/di.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/services/biometric_enrollment_recovery.dart';
import '../../../../core/services/biometric_service.dart';
import '../../../../core/theme/app_palette.dart';
import '../biometric_enrollment_scope.dart';
import 'biometric_result_bottom_sheet.dart';

enum BiometricScanMethod { face, fingerprint, device }

enum _Phase { checking, authenticating, saving, success, failure }

/// Shared scan presentation and attempt ownership. The arc is decorative;
/// only a successful OS result may reach enrollment persistence.
class BiometricScanScreen extends StatefulWidget {
  const BiometricScanScreen({
    super.key,
    required this.method,
    this.biometricService,
    this.apiClient,
    this.enrollment,
  });
  final BiometricScanMethod method;
  final BiometricService? biometricService;
  final ApiClient? apiClient;
  final BiometricEnrollmentRecovery? enrollment;
  @override
  State<BiometricScanScreen> createState() => _BiometricScanScreenState();
}

class _BiometricScanScreenState extends State<BiometricScanScreen>
    with WidgetsBindingObserver {
  BiometricPrompt? _prompt;
  late final BiometricService _service;
  late final ApiClient _api;
  BiometricEnrollmentRecovery? _enrollment;
  bool _previouslyEnabled = false, _recovering = false, _accessKnown = true;
  BiometricIssue? _issue;
  _Phase _phase = _Phase.checking;
  bool _running = false, _sheetOpen = false;
  int _attempt = 0, _visibilityEpoch = 0;
  Completer<void>? _visibilityChanged;
  bool get _face => widget.method == BiometricScanMethod.face;
  bool get _foreground =>
      WidgetsBinding.instance.lifecycleState == null ||
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
  bool get _visible =>
      mounted && _foreground && (ModalRoute.of(context)?.isCurrent ?? true);
  bool _active(int version) => mounted && _attempt == version;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _service = widget.biometricService ?? getIt<BiometricService>();
    _api = widget.apiClient ?? getIt<ApiClient>();
    WidgetsBinding.instance.addPostFrameCallback((_) => _startScan());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _enrollment ??= widget.enrollment ?? enrollmentFor(context, _service, _api);
    // ModalRoute dependencies notify when another route covers/uncovers us.
    ModalRoute.of(context);
    WidgetsBinding.instance.addPostFrameCallback((_) => _resumeVisibleWork());
  }

  void _notifyVisibility() {
    final pending = _visibilityChanged;
    _visibilityChanged = null;
    if (pending != null && !pending.isCompleted) pending.complete();
  }

  Future<bool> _waitUntilVisible(int version) async {
    while (_active(version) && !_visible) {
      _visibilityChanged ??= Completer<void>();
      await _visibilityChanged!.future;
    }
    return _active(version);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Native biometric UI can itself make an app inactive (notably on iOS).
    // Cancel when the app is actually hidden/paused/detached, not merely inactive.
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _visibilityEpoch++;
      _interrupt();
    }
    _resumeVisibleWork();
  }

  void _abandon() {
    _attempt++;
    final prompt = _prompt;
    _prompt = null;
    if (prompt != null) unawaited(prompt.cancel());
    _notifyVisibility();
  }

  void _interrupt() {
    if (!mounted ||
        !_running ||
        (_phase != _Phase.checking && _phase != _Phase.authenticating)) {
      return;
    }
    _abandon();
    setState(() {
      _running = false;
      _phase = _Phase.failure;
      _issue = BiometricIssue.canceled;
    });
  }

  void _resumeVisibleWork() {
    if (!mounted) return;
    _notifyVisibility();
    if (!(ModalRoute.of(context)?.isCurrent ?? true) && !_sheetOpen) {
      _visibilityEpoch++;
      _interrupt();
    }
    // No queued prompt/retry on resume. The user explicitly taps Try Again.
  }

  @override
  void dispose() {
    _abandon();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _startScan() {
    if (!mounted || _running || _sheetOpen || _phase == _Phase.success) return;
    if (!_visible) return;
    _attempt++;
    setState(() {
      _issue = null;
      _phase = _Phase.checking;
      _running = true;
    });
    unawaited(_enroll(_attempt));
  }

  Future<void> _enroll(int version) async {
    if (!_active(version) || _phase != _Phase.checking) return;
    setState(() => _phase = _Phase.checking);
    try {
      if (!await _waitUntilVisible(version)) return;
      try {
        _previouslyEnabled = await _service.isBiometricEnabled();
        _accessKnown = true;
        _recovering = await _enrollment!.pending() != null;
      } catch (_) {
        _accessKnown = false;
        _issue = BiometricIssue.saveFailed;
        if (await _waitUntilVisible(version)) {
          await _presentResult(version, false);
        }
        return;
      }
      if (!await _waitUntilVisible(version)) return;
      final capability = await _service.capability();
      if (!await _waitUntilVisible(version)) return;
      if (!capability.ready) {
        _issue = capability.issue ?? BiometricIssue.unavailable;
        await _presentResult(version, false);
        return;
      }
      final requested = _face
          ? BiometricModality.face
          : BiometricModality.fingerprint;
      if (widget.method != BiometricScanMethod.device &&
          !capability.modalities.contains(BiometricModality.device) &&
          !capability.modalities.contains(requested)) {
        _issue = BiometricIssue.methodChanged;
        await _presentResult(version, false);
        return;
      }
      setState(() => _phase = _Phase.authenticating);
      final prompt = _service.beginVerification(
        reason: 'Confirm biometric sign-in on Bonde using your device prompt.',
      );
      _prompt = prompt;
      final outcome = await prompt.result;
      if (identical(_prompt, prompt)) _prompt = null;
      if (!await _waitUntilVisible(version)) return;
      if (!outcome.succeeded) {
        _issue = outcome.issue;
        await _presentResult(version, false);
        return;
      }
      setState(() => _phase = _Phase.saving);
      // The durable transaction outlives this route. Disposing UI cannot leave
      // a successfully reported enrollment without its local write.
      await _enrollment!.enable(outcome);
      if (!await _waitUntilVisible(version)) return;
      await _presentResult(version, true);
    } catch (_) {
      if (await _waitUntilVisible(version)) {
        if (_phase == _Phase.saving) {
          try {
            _previouslyEnabled = await _service.isBiometricEnabled();
          } catch (_) {
            _accessKnown = false;
          }
        }
        _issue = _phase == _Phase.saving
            ? BiometricIssue.saveFailed
            : BiometricIssue.unavailable;
        await _presentResult(version, false);
      }
    }
  }

  Future<void> _presentResult(int version, bool success) async {
    if (!_active(version) || _sheetOpen) return;
    setState(() {
      _running = false;
      _phase = success ? _Phase.success : _Phase.failure;
      _sheetOpen = true;
    });
    // Consume the sheet result once after dismissal. Its callback does not
    // start another attempt while the previous sheet is still closing.
    int? retryIntentEpoch;
    final result = await BiometricResultBottomSheet.show(
      context,
      isSuccess: success,
      issue: success ? null : _issue,
      message: success ? null : _failureMessage,
      action: _issue == BiometricIssue.saveFailed ? 'Resume Setup' : null,
      onPrimaryAction: () {},
      onPrimaryIntent: () => retryIntentEpoch = _visibilityEpoch,
    );
    if (!_active(version)) return;
    setState(() => _sheetOpen = false);
    if (success) {
      if (await _waitUntilVisible(version)) {
        if (mounted) context.go(AppRoutes.home);
      }
    } else if (result == BiometricSheetResult.primary) {
      if (_issue?.retryable == false) {
        _back();
        return;
      }
      // A tap predating background/cover is not a fresh retry intent.
      if (retryIntentEpoch != _visibilityEpoch || !_visible) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_active(version) &&
            retryIntentEpoch == _visibilityEpoch &&
            _visible) {
          _startScan();
        }
      });
    }
  }

  void _back() {
    // Do not interrupt the server/local commit halfway through. OS prompt
    // cancellation and earlier exits invalidate any late authentication reply.
    if (_phase == _Phase.saving || _sheetOpen) return;
    _abandon();
    _running = false;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.biometrics);
    }
  }

  String? get _failureMessage => _issue == BiometricIssue.saveFailed
      ? (!_accessKnown
            ? 'Setup is unfinished and Bonde could not confirm the saved access setting. Resume setup when device storage is available. Your Bonde passcode remains available.'
            : _previouslyEnabled
            ? 'Biometric access is enabled on this device, but setup needs to be confirmed. Resume setup to verify your device and finish syncing. Your existing access has been kept.'
            : 'Your device was verified, but setup is unfinished. Biometric access is still off. Resume setup to verify again and finish saving. Your Bonde passcode remains available.')
      : (_previouslyEnabled && _issue == BiometricIssue.canceled
            ? 'Device verification was canceled. Your existing biometric access has not changed. You can try again or return to setup.'
            : null);

  String get _instruction => switch (_phase) {
    _Phase.checking => 'Checking device\navailability…',
    _Phase.authenticating => 'Complete verification in\nyour device’s prompt.',
    _Phase.saving =>
      _recovering
          ? 'Recovering biometric setup…'
          : 'Finishing biometric setup…',
    _Phase.success => 'Device verification successful',
    _Phase.failure =>
      _failureMessage ??
          _issue?.message ??
          'Verification was not completed. Tap Retry to try again.',
  };

  @override
  Widget build(BuildContext context) => PopScope<Object?>(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _back();
    },
    child: AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Brand.background,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: Brand.background),
          Positioned.fill(
            child: IgnorePointer(
              child: Image.asset(
                'assets/images/background/background-blur.png',
                fit: BoxFit.fill,
                excludeFromSemantics: true,
              ),
            ),
          ),
          Scaffold(
            backgroundColor: Colors.transparent,
            body: SafeArea(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 389.6),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: SizedBox(
                            width: 44,
                            height: 44,
                            child: IconButton(
                              tooltip: 'Back',
                              onPressed: _phase == _Phase.saving ? null : _back,
                              style: IconButton.styleFrom(
                                backgroundColor: const Color(0xFF1B1B1D),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(
                                Icons.arrow_back_ios_new,
                                size: 16,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 36),
                        Semantics(
                          header: true,
                          child: Text(
                            _face
                                ? 'Face Recognition'
                                : widget.method == BiometricScanMethod.device
                                ? 'Device Biometrics'
                                : 'Fingerprint Scan',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: 'Geist',
                              fontSize: 18,
                              height: 23 / 18,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Follow your device’s biometric prompt\nto continue.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Geist',
                            fontSize: 14,
                            height: 18 / 14,
                            color: Color(0xFFC8C8C9),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 32),
                          child: Center(
                            child: LayoutBuilder(
                              builder: (context, box) => _viewport(
                                math.min(_face ? 280.0 : 180.0, box.maxWidth),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            _instruction,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: 'Geist',
                              fontSize: 14,
                              height: 18 / 14,
                              color: Color(0xFF8E8E93),
                            ),
                          ),
                        ),
                        if (_phase == _Phase.failure && !_sheetOpen) ...[
                          const SizedBox(height: 12),
                          Center(
                            child: TextButton(
                              onPressed: _issue?.retryable == false
                                  ? _back
                                  : _startScan,
                              style: TextButton.styleFrom(
                                minimumSize: const Size(48, 44),
                                foregroundColor: Brand.primary,
                                textStyle: const TextStyle(
                                  fontFamily: 'Geist',
                                  fontSize: 16,
                                ),
                              ),
                              child: Text(
                                _issue == BiometricIssue.saveFailed
                                    ? 'Resume Setup'
                                    : _issue?.action ?? 'Retry',
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _viewport(double size) {
    final result = _phase == _Phase.success || _phase == _Phase.failure;
    final color = result
        ? (_phase == _Phase.success
              ? Brand.success
              : _issue?.neutral == true
              ? Brand.primary
              : const Color(0xFFE53935))
        : (_face ? Brand.primary : const Color(0xFFFF6B00));
    final canRetry =
        _phase == _Phase.failure &&
        !_sheetOpen &&
        !_running &&
        _issue?.retryable != false;
    return Semantics(
      label: _face
          ? 'Face illustration. Authentication uses your device prompt.'
          : 'Device illustration. Authentication uses your device prompt.',
      excludeSemantics: true,
      button: canRetry,
      onTap: canRetry ? _startScan : null,
      child: GestureDetector(
        onTap: canRetry ? _startScan : null,
        child: SizedBox(
          key: ValueKey('biometric-scan-${widget.method.name}-viewport'),
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (_face)
                ClipOval(
                  child: Image.asset(
                    'assets/icons/biometrics/scan-portrait.png',
                    width: size,
                    height: size,
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                  ),
                )
              else
                Container(
                  key: const ValueKey('biometric-fingerprint-inner'),
                  width: size * 160 / 180,
                  height: size * 160 / 180,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFF16161F),
                  ),
                  child: Center(
                    child: Image.asset(
                      widget.method == BiometricScanMethod.device
                          ? 'assets/icons/biometrics/security.png'
                          : 'assets/icons/biometrics/scan-fingerprint.png',
                      width: size * 56 / 180,
                      height: size * 56 / 180,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
              SizedBox(
                key: const ValueKey('biometric-scan-ring'),
                width: _face ? size * 200 / 280 : size,
                height: _face ? size * 200 / 280 : size,
                child: CustomPaint(
                  painter: CircularProgressArcPainter(
                    progress: result ? 1 : .45,
                    arcColor: color,
                    trackColor: result ? color : const Color(0xFF2B1A16),
                    strokeWidth: 5,
                  ),
                ),
              ),
              if (_face && !result)
                Positioned(
                  bottom: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black87,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Illustration',
                      style: TextStyle(
                        fontFamily: 'Geist',
                        fontSize: 11,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              if (result) ...[
                Container(
                  width: size,
                  height: size,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.black45,
                  ),
                ),
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color,
                  ),
                  child: Icon(
                    _phase == _Phase.success
                        ? Icons.check
                        : _issue?.neutral == true
                        ? Icons.info_outline
                        : Icons.close,
                    size: 32,
                    color: Colors.white,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class CircularProgressArcPainter extends CustomPainter {
  CircularProgressArcPainter({
    required this.progress,
    required this.arcColor,
    required this.trackColor,
    required this.strokeWidth,
  });
  final double progress, strokeWidth;
  final Color arcColor, trackColor;
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;
    final track = Paint()
      ..color = trackColor
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(center, radius, track);
    final arc = Paint()
      ..color = arcColor
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(covariant CircularProgressArcPainter old) =>
      old.progress != progress ||
      old.arcColor != arcColor ||
      old.trackColor != trackColor ||
      old.strokeWidth != strokeWidth;
}

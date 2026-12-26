import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/biometric_enrollment.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/features/biometrics/presentation/widgets/biometric_result_bottom_sheet.dart';

enum BiometricScanMethod { face, fingerprint, device }

enum _Phase { preparing, checking, authenticating, saving, success, failure }

/// Shared scan presentation and attempt ownership. Animation is decorative;
/// only a successful OS result may reach enrollment persistence.
class BiometricScanScreen extends StatefulWidget {
  const BiometricScanScreen({
    super.key,
    required this.method,
    this.biometricService,
    this.apiClient,
  });
  final BiometricScanMethod method;
  final BiometricService? biometricService;
  final ApiClient? apiClient;
  @override
  State<BiometricScanScreen> createState() => _BiometricScanScreenState();
}

class _BiometricScanScreenState extends State<BiometricScanScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller;
  late final BiometricService _service;
  late final ApiClient _api;
  BiometricIssue? _issue;
  _Phase _phase = _Phase.preparing;
  bool _running = false, _sheetOpen = false, _retryWhenVisible = false;
  int _attempt = 0;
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
    _controller =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 2800),
        )..addStatusListener((status) {
          if (status == AnimationStatus.completed &&
              _running &&
              _phase == _Phase.preparing) {
            unawaited(_enroll(_attempt));
          }
        });
    WidgetsBinding.instance.addPostFrameCallback((_) => _startScan());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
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
  void didChangeAppLifecycleState(AppLifecycleState state) =>
      _resumeVisibleWork();

  void _resumeVisibleWork() {
    if (!mounted) return;
    _notifyVisibility();
    if (!_visible) {
      if (_phase == _Phase.preparing) _controller.stop(canceled: false);
      return;
    }
    if (_retryWhenVisible) {
      _retryWhenVisible = false;
      _startScan();
    } else if (_phase == _Phase.preparing &&
        _running &&
        !_controller.isAnimating &&
        !_controller.isCompleted) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _attempt++;
    WidgetsBinding.instance.removeObserver(this);
    _notifyVisibility();
    _controller.dispose();
    super.dispose();
  }

  void _startScan() {
    if (!mounted || _running || _sheetOpen || _phase == _Phase.success) return;
    if (!_visible) {
      _retryWhenVisible = true;
      return;
    }
    _attempt++;
    setState(() {
      _issue = null;
      _phase = _Phase.preparing;
      _running = true;
    });
    _controller.forward(from: 0);
  }

  Future<void> _enroll(int version) async {
    if (!_active(version) || _phase != _Phase.preparing) return;
    setState(() => _phase = _Phase.checking);
    try {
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
      final outcome = await _service.verification(
        reason: 'Confirm biometric sign-in on Bonde using your device prompt.',
      );
      if (!await _waitUntilVisible(version)) return;
      if (!outcome.succeeded) {
        _issue = outcome.issue;
        await _presentResult(version, false);
        return;
      }
      setState(() => _phase = _Phase.saving);
      await recordLocalBiometricEnrollment(
        _api,
        enabled: true,
        // local_auth does not report which modality actually authenticated.
        type: 'DEVICE',
      );
      if (!_active(version)) return;
      await _service.setBiometricEnabled(true);
      if (!await _waitUntilVisible(version)) return;
      await _presentResult(version, true);
    } catch (_) {
      if (await _waitUntilVisible(version)) {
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
    final result = await BiometricResultBottomSheet.show(
      context,
      isSuccess: success,
      issue: success ? null : _issue,
      onPrimaryAction: () {},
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
      _retryWhenVisible = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _resumeVisibleWork());
    }
  }

  void _back() {
    // Do not interrupt the server/local commit halfway through. OS prompt
    // cancellation and earlier exits invalidate any late authentication reply.
    if (_phase == _Phase.saving || _sheetOpen) return;
    _attempt++;
    _running = false;
    _controller.stop(canceled: false);
    _notifyVisibility();
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.biometrics);
    }
  }

  String get _instruction => switch (_phase) {
    _Phase.preparing => 'Preparing secure\ndevice verification.',
    _Phase.checking => 'Checking device\navailability…',
    _Phase.authenticating => 'Complete verification in\nyour device’s prompt.',
    _Phase.saving => 'Finishing biometric setup…',
    _Phase.success => 'Device verification successful',
    _Phase.failure =>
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
                              child: Text(_issue?.action ?? 'Retry'),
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
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) => CustomPaint(
                    painter: CircularProgressArcPainter(
                      progress: result
                          ? 1
                          : (_phase == _Phase.preparing
                                ? _controller.value * .72
                                : .45),
                      arcColor: color,
                      trackColor: result ? color : const Color(0xFF2B1A16),
                      strokeWidth: 5,
                    ),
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

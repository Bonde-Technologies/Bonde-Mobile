import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/di.dart';
import '../../../core/network/api_client.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/services/biometric_enrollment_recovery.dart';
import '../../../core/services/biometric_service.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/bonde_heading.dart';
import 'biometric_enrollment_scope.dart';

/// The biometric option the user wants to enroll. Selection alone neither
/// authenticates nor asserts that the OS supports a particular modality.
enum BiometricType { face, fingerprint, device }

/// Optional post-passcode offer. The caller records that this device was asked;
/// selection, Back and Not Right Now never write an enrollment preference.
/// Scan screens still own the actual OS authentication and enrollment result.
class EnableBiometricsScreen extends StatefulWidget {
  const EnableBiometricsScreen({
    super.key,
    this.biometricService,
    this.enrollment,
  });
  final BiometricService? biometricService;
  final BiometricEnrollmentRecovery? enrollment;

  @override
  State<EnableBiometricsScreen> createState() => _EnableBiometricsScreenState();
}

class _EnableBiometricsScreenState extends State<EnableBiometricsScreen>
    with WidgetsBindingObserver {
  late final BiometricService _service;
  BiometricCapability? _capability;
  BiometricEnrollmentRecovery? _enrollment;
  bool _pending = false, _pendingDisable = false;
  String? _recoveryError;
  int _probe = 0;
  bool _checking = true;

  @override
  void initState() {
    super.initState();
    _service = widget.biometricService ?? getIt<BiometricService>();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _enrollment ??=
        widget.enrollment ??
        enrollmentFor(context, _service, getIt<ApiClient>());
    _readPending();
  }

  Future<void> _readPending() async {
    try {
      final pending = await _enrollment!.pending();
      if (mounted) {
        setState(() {
          _pending = pending != null;
          _pendingDisable = pending?.enabled == false;
          _recoveryError = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _recoveryError =
              'Could not read setup progress. Check device storage and try again.',
        );
      }
    }
  }

  @override
  void dispose() {
    _probe++;
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_opening) _refresh();
  }

  Future<bool> _refresh() async {
    final version = ++_probe;
    if (_enrollment != null) unawaited(_readPending());
    setState(() => _checking = true);
    BiometricCapability capability;
    try {
      capability = await _service.capability();
    } catch (_) {
      capability = const BiometricCapability(issue: BiometricIssue.unavailable);
    }
    if (!mounted || version != _probe) return false;
    setState(() {
      _capability = capability;
      _checking = false;
      if (capability.ready &&
          !capability.modalities.any((m) => m.name == _selected.name)) {
        _selected = BiometricType.values.firstWhere(
          (m) => capability.modalities.any((v) => v.name == m.name),
        );
      }
    });
    return capability.ready;
  }

  BiometricType _selected = BiometricType.face;
  bool _opening = false;

  void _select(BiometricType type) {
    if (!_opening && !_checking) setState(() => _selected = type);
  }

  Future<void> _onContinue() async {
    if (_opening) return;
    setState(() => _opening = true);
    try {
      if (_pendingDisable) {
        await _enrollment!.disable();
        await _readPending();
        return;
      }
      final selected = _selected;
      if (!await _refresh() || !mounted || selected != _selected) return;
      await context.push<void>(
        _selected == BiometricType.face
            ? AppRoutes.faceRecognition
            : _selected == BiometricType.fingerprint
            ? AppRoutes.fingerprintScan
            : AppRoutes.deviceBiometrics,
      );
    } catch (_) {
      if (mounted) {
        setState(
          () => _recoveryError =
              'Setup is still unfinished. Your current biometric access has not changed. Try again when your connection and device storage are available.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _opening = false);
        await _refresh();
      }
    }
  }

  void _skip() {
    if (!_opening) context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) => PopScope<Object?>(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _skip();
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
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            width: 56,
                            height: 56,
                            decoration: const BoxDecoration(
                              color: Color(0xFF1B1B1D),
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Image.asset(
                                'assets/icons/biometrics/security.png',
                                width: 28,
                                height: 28,
                                excludeFromSemantics: true,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Semantics(
                          header: true,
                          child: const BondeHeading(
                            'Enable Biometrics',
                            style: TextStyle(
                              fontFamily: 'Geist',
                              fontSize: 28,
                              height: 36 / 28,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Use biometrics enrolled on your device to secure your account. Your device controls the verification method.',
                          style: TextStyle(
                            fontFamily: 'Geist',
                            fontSize: 14,
                            height: 18 / 14,
                            color: Color(0xFFC8C8C9),
                          ),
                        ),
                        const SizedBox(height: 18),
                        if (_pending || _recoveryError != null) ...[
                          Semantics(
                            liveRegion: true,
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1B1B1D),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Brand.primary),
                              ),
                              child: Text(
                                _recoveryError ??
                                    (_pendingDisable
                                        ? 'Biometric access is off on this device. Finish syncing this change when you are online.'
                                        : 'Biometric setup is unfinished. Resume setup to verify your device again and finish saving. Your current access has not changed.'),
                                style: const TextStyle(
                                  fontFamily: 'Geist',
                                  fontSize: 14,
                                  height: 1.4,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                        ],
                        if (_checking)
                          Semantics(
                            liveRegion: true,
                            child: const Text(
                              'Checking device biometrics…',
                              style: TextStyle(
                                color: Colors.white,
                                fontFamily: 'Geist',
                              ),
                            ),
                          )
                        else if (_capability?.ready != true) ...[
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              (_capability?.issue ?? BiometricIssue.unavailable)
                                  .title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontFamily: 'Geist',
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            (_capability?.issue ?? BiometricIssue.unavailable)
                                .message,
                            style: const TextStyle(
                              color: Color(0xFFC8C8C9),
                              fontFamily: 'Geist',
                              fontSize: 14,
                              height: 1.5,
                            ),
                          ),
                          TextButton(
                            onPressed: _opening ? null : _refresh,
                            child: const Text('Check Again'),
                          ),
                        ] else ...[
                          if (_capability!.modalities.contains(
                            BiometricModality.face,
                          )) ...[
                            _card(
                              type: BiometricType.face,
                              title: 'Face Recognition',
                              description:
                                  'Use face authentication enrolled in your device settings.',
                            ),
                            const SizedBox(height: 18),
                          ],
                          if (_capability!.modalities.contains(
                            BiometricModality.fingerprint,
                          )) ...[
                            _card(
                              type: BiometricType.fingerprint,
                              title: 'Fingerprint Scan',
                              description:
                                  'Use a fingerprint enrolled in your device settings.',
                            ),
                          ],
                          if (_capability!.modalities.contains(
                            BiometricModality.device,
                          ))
                            _card(
                              type: BiometricType.device,
                              title: 'Device Biometrics',
                              description:
                                  'Verify using your device’s secure biometric prompt. Your device chooses the available sensor.',
                            ),
                        ],
                        const SizedBox(height: 46),
                        FilledButton(
                          onPressed:
                              _opening ||
                                  _checking ||
                                  (_capability?.ready != true &&
                                      !_pendingDisable)
                              ? null
                              : _onContinue,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(double.infinity, 56),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 16,
                            ),
                            backgroundColor: Brand.primary,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: Brand.primaryDarker,
                            shape: const StadiumBorder(),
                            textStyle: const TextStyle(
                              fontFamily: 'Geist',
                              fontSize: 16,
                              height: 1.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          child: Text(
                            _pendingDisable
                                ? 'Retry Sync'
                                : _pending
                                ? 'Resume Setup'
                                : 'Continue',
                          ),
                        ),
                        const SizedBox(height: 10),
                        Center(
                          child: TextButton(
                            onPressed: _opening ? null : _skip,
                            style: TextButton.styleFrom(
                              minimumSize: const Size(48, 44),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 12,
                              ),
                              foregroundColor: const Color(0xFFC8C8C9),
                              textStyle: const TextStyle(
                                fontFamily: 'Geist',
                                fontSize: 14,
                                height: 20 / 14,
                              ),
                            ),
                            child: const Text('Not Right Now'),
                          ),
                        ),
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

  Widget _card({
    required BiometricType type,
    required String title,
    required String description,
    String? badge,
  }) {
    final selected = _selected == type;
    const corners = BorderRadius.vertical(
      top: Radius.circular(16),
      bottom: Radius.circular(24),
    );
    return Semantics(
      key: ValueKey('biometric-choice-${type.name}'),
      container: true,
      button: true,
      checked: selected,
      inMutuallyExclusiveGroup: true,
      enabled: !_opening,
      label: '$title${badge == null ? '' : '. $badge'}. $description',
      excludeSemantics: true,
      onTap: _opening ? null : () => _select(type),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          borderRadius: corners,
          boxShadow: [
            BoxShadow(
              color: Color(0x40000000),
              offset: Offset(0, 8),
              blurRadius: 16,
            ),
          ],
        ),
        child: Material(
          color: selected ? const Color(0xFF232225) : const Color(0xFF1B1B1D),
          shape: RoundedRectangleBorder(
            borderRadius: corners,
            side: BorderSide(
              color: selected ? Brand.primary : const Color(0x15FFFFFF),
              width: selected ? 2 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: _opening ? null : () => _select(type),
            borderRadius: corners,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: type == BiometricType.face
                          ? Colors.transparent
                          : const Color(0xFF232225),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Image.asset(
                        type == BiometricType.face
                            ? 'assets/icons/biometrics/person.png'
                            : type == BiometricType.fingerprint
                            ? 'assets/icons/biometrics/fingerprint.png'
                            : 'assets/icons/biometrics/security.png',
                        width: 24,
                        height: 24,
                        excludeFromSemantics: true,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 10,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 18,
                          height: 22 / 18,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      if (badge != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF3A1A05),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            badge,
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 11,
                              height: 13 / 11,
                              fontWeight: FontWeight.w600,
                              color: Brand.primary,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14,
                      height: 20 / 14,
                      color: Color(0xFFC8C8C9),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/theme/app_palette.dart';

/// The biometric option the user wants to enroll. Selection alone neither
/// authenticates nor asserts that the OS supports a particular modality.
enum BiometricType { face, fingerprint }

/// Optional post-passcode offer. The caller records that this device was asked;
/// selection, Back and Not Right Now never write an enrollment preference.
/// Scan screens still own the actual OS authentication and enrollment result.
class EnableBiometricsScreen extends StatefulWidget {
  const EnableBiometricsScreen({super.key});

  @override
  State<EnableBiometricsScreen> createState() => _EnableBiometricsScreenState();
}

class _EnableBiometricsScreenState extends State<EnableBiometricsScreen> {
  BiometricType _selected = BiometricType.face;
  bool _opening = false;

  void _select(BiometricType type) {
    if (!_opening) setState(() => _selected = type);
  }

  Future<void> _onContinue() async {
    if (_opening) return;
    setState(() => _opening = true);
    try {
      await context.push<void>(
        _selected == BiometricType.face
            ? AppRoutes.faceRecognition
            : AppRoutes.fingerprintScan,
      );
    } finally {
      if (mounted) setState(() => _opening = false);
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
                          child: const Text(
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
                          'Choose your preferred method of biometric authentication to secure your account.',
                          style: TextStyle(
                            fontFamily: 'Geist',
                            fontSize: 14,
                            height: 18 / 14,
                            color: Color(0xFFC8C8C9),
                          ),
                        ),
                        const SizedBox(height: 18),
                        _card(
                          type: BiometricType.face,
                          title: 'Face Recognition',
                          description:
                              'Scan your facial features instantly using your front camera setup.',
                          badge: 'Recommended',
                        ),
                        const SizedBox(height: 18),
                        _card(
                          type: BiometricType.fingerprint,
                          title: 'Fingerprint Scan',
                          description:
                              "Authenticate using your device's built-in physical fingerprint reader.",
                        ),
                        const SizedBox(height: 46),
                        FilledButton(
                          onPressed: _opening ? null : _onContinue,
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
                          child: const Text('Continue'),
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
                            : 'assets/icons/biometrics/fingerprint.png',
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

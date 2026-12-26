import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'package:bonde/core/widgets/bonde_screen_background.dart';

/// The biometric option the user wants to enroll.
enum BiometricType { face, fingerprint }

/// Post-login onboarding screen: choose a biometric method, then the chosen
/// scan screen runs the OS enrollment prompt and registers the device before
/// reaching the shell.
///
/// Reached from the passcode setup screen, and only once per device: the caller
/// checks `StorageKeys.biometricsPrompted` first and records it before routing
/// here. "Not Right Now" is therefore final for this device — the flag is
/// already set, so there is nothing left to write on the way out.
///
/// It is deliberately *not* a router gate. When it was one, the flag was
/// in-memory and reset on logout, so the offer came back on every subsequent
/// login regardless of the user's answer.
class EnableBiometricsScreen extends StatefulWidget {
  const EnableBiometricsScreen({super.key});

  @override
  State<EnableBiometricsScreen> createState() => _EnableBiometricsScreenState();
}

class _EnableBiometricsScreenState extends State<EnableBiometricsScreen> {
  BiometricType _selected = BiometricType.face;

  bool get _isFace => _selected == BiometricType.face;

  void _select(BiometricType type) {
    setState(() => _selected = type);
  }

  /// Continue opens the scan screen for the selected method, which runs the OS
  /// prompt after the scan animation.
  void _onContinue() {
    context.push(
      _isFace ? AppRoutes.faceRecognition : AppRoutes.fingerprintScan,
    );
  }

  void _skip() {
    // No persistence needed here — the caller already marked this device as
    // asked before routing. Writing it again would be redundant, and *not*
    // writing it is what makes the skip final.
    context.go(AppRoutes.home);
  }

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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SizedBox(height: context.dsH(24)),
                _buildShieldIcon(context),
                SizedBox(height: context.dsH(24)),
                _buildHeader(context),
                SizedBox(height: context.dsH(32)),
                _buildBiometricCard(
                  context,
                  type: BiometricType.face,
                  iconAsset: 'assets/icons/biometrics/person.png',
                  title: 'Face Recognition',
                  description:
                      'Scan your facial features instantly using your front camera setup.',
                  badgeText: 'Recommended',
                ),
                SizedBox(height: context.dsH(16)),
                _buildBiometricCard(
                  context,
                  type: BiometricType.fingerprint,
                  iconAsset: 'assets/icons/biometrics/fingerprint.png',
                  title: 'Fingerprint Scan',
                  description:
                      "Authenticate using your device's built-in physical fingerprint reader.",
                ),
                const Spacer(),
                _buildContinue(context),
                SizedBox(height: context.dsH(16)),
                _buildNotRightNow(context),
                SizedBox(height: context.dsH(20)),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _buildShieldIcon(BuildContext context) => Container(
    width: context.dsW(52),
    height: context.dsW(52),
    decoration: BoxDecoration(
      color: const Color(0xFF221E1F),
      shape: BoxShape.circle,
      border: Border.all(color: Colors.white.withValues(alpha: 0.05), width: 1),
    ),
    child: Center(
      child: Image.asset(
        'assets/icons/biometrics/security.png',
        width: context.dsW(26),
        height: context.dsW(26),
      ),
    ),
  );

  Widget _buildHeader(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      Text(
        'Enable Biometrics',
        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
          color: Colors.white,
          fontSize: context.dsSp(30),
          fontWeight: FontWeight.bold,
        ),
      ),
      SizedBox(height: context.dsH(8)),
      Text(
        'Choose your preferred method of biometric authentication to secure your account.',
        style: TextStyle(
          color: Colors.white60,
          fontSize: context.dsSp(14),
          height: 1.4,
        ),
      ),
    ],
  );

  Widget _buildBiometricCard(
    BuildContext context, {
    required BiometricType type,
    required String iconAsset,
    required String title,
    required String description,
    String? badgeText,
  }) {
    final bool isSelected = _selected == type;

    return GestureDetector(
      onTap: () => _select(type),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        padding: EdgeInsets.all(context.dsW(20)),
        decoration: BoxDecoration(
          color: const Color(0xFF1E1A1A).withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(context.dsR(20)),
          border: Border.all(
            color: isSelected
                ? Brand.primary
                : Colors.white.withValues(alpha: 0.06),
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // Icon badge
            Container(
              width: context.dsW(44),
              height: context.dsW(44),
              decoration: BoxDecoration(
                color: const Color(0xFF2B2627),
                borderRadius: BorderRadius.circular(context.dsR(12)),
              ),
              child: Center(
                child: Image.asset(
                  iconAsset,
                  width: context.dsW(24),
                  height: context.dsW(24),
                ),
              ),
            ),
            SizedBox(height: context.dsH(16)),
            Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  children: <Widget>[
                    Text(
                      title,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: context.dsSp(18),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (badgeText != null) ...<Widget>[
                      SizedBox(width: context.dsW(10)),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: context.dsW(8),
                          vertical: context.dsH(3),
                        ),
                        decoration: BoxDecoration(
                          color: Brand.primaryContainer,
                          borderRadius: BorderRadius.circular(context.dsR(6)),
                        ),
                        child: Text(
                          badgeText,
                          style: TextStyle(
                            color: Brand.secondary,
                            fontSize: context.dsSp(11),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            SizedBox(height: context.dsH(8)),
            Text(
              description,
              style: TextStyle(
                color: Colors.white60,
                fontSize: context.dsSp(13),
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContinue(BuildContext context) => SizedBox(
    width: double.infinity,
    height: context.dsH(54),
    child: FilledButton(
      onPressed: _onContinue,
      style: FilledButton.styleFrom(
        backgroundColor: Brand.primary,
        foregroundColor: Brand.onPrimary,
        disabledBackgroundColor: Brand.primaryDarker,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(context.dsR(28)),
        ),
        textStyle: TextStyle(
          color: Colors.white,
          fontSize: context.dsSp(17),
          fontWeight: FontWeight.w600,
        ),
      ),
      child: const Text('Continue'),
    ),
  );

  Widget _buildNotRightNow(BuildContext context) => Center(
    child: TextButton(
      onPressed: _skip,
      style: TextButton.styleFrom(
        padding: EdgeInsets.symmetric(vertical: context.dsH(8)),
      ),
      child: Text(
        'Not Right Now',
        style: TextStyle(
          color: Colors.white70,
          fontSize: context.dsSp(15),
          fontWeight: FontWeight.w500,
        ),
      ),
    ),
  );
}

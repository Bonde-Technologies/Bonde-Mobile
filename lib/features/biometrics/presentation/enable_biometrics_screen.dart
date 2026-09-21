import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_globals.dart';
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

/// The biometric option the user wants to enroll.
enum BiometricType { face, fingerprint }

/// Post-login onboarding screen: choose a biometric method, trigger the OS
/// enrollment prompt, then register the device before reaching the shell.
///
/// Reached via the biometrics onboarding gate in the router when the session
/// profile reports no enrolled biometric. "Not Right Now" defers enrollment to
/// the next fresh login (in-memory skip, see [AppGlobals.biometricsSkipped]).
class EnableBiometricsScreen extends StatefulWidget {
  const EnableBiometricsScreen({
    super.key,
    this.biometricService,
    this.apiClient,
  });

  /// Optional pre-built services; defaults to the service locator. Injected in
  /// tests.
  final BiometricService? biometricService;
  final ApiClient? apiClient;

  @override
  State<EnableBiometricsScreen> createState() => _EnableBiometricsScreenState();
}

class _EnableBiometricsScreenState extends State<EnableBiometricsScreen> {
  late final BiometricService _biometricService;
  late final ApiClient _apiClient;

  BiometricType _selected = BiometricType.face;

  /// True while the OS biometric dialog is on screen (disables taps).
  bool _prompting = false;

  @override
  void initState() {
    super.initState();
    _biometricService = widget.biometricService ?? getIt<BiometricService>();
    _apiClient = widget.apiClient ?? getIt<ApiClient>();
  }

  bool get _isFace => _selected == BiometricType.face;

  String get _methodName => _isFace ? 'Face Recognition' : 'Fingerprint Scan';

  String get _reason =>
      'Authenticate with $_methodName to enable biometric sign-in on Bonde.';

  String get _enrollmentType => _isFace ? 'FACE' : 'FINGERPRINT';

  void _select(BiometricType type) {
    if (_prompting) return;
    setState(() => _selected = type);
  }

  /// Continue: face recognition opens the scan screen (which runs the OS
  /// prompt after the scan animation); fingerprint enrolls directly here.
  void _onContinue() {
    if (_prompting) return;
    if (_isFace) {
      context.push(AppRoutes.faceRecognition);
      return;
    }
    unawaited(_enroll());
  }

  /// Runs the OS acceptance prompt for the selected method, then persists the
  /// enrollment locally, reports the device to the server and presents the
  /// result sheet.
  Future<void> _enroll() async {
    if (_prompting) return;

    final bool available = await _biometricService.isBiometricAvailable();
    if (!mounted) return;
    if (!available) {
      await BiometricResultBottomSheet.show(
        context,
        isSuccess: false,
        onPrimaryAction: () => unawaited(_enroll()),
      );
      return;
    }

    setState(() => _prompting = true);
    final bool granted = await _biometricService.authenticate(reason: _reason);
    if (!mounted) return;
    setState(() => _prompting = false);

    if (!granted) {
      await BiometricResultBottomSheet.show(
        context,
        isSuccess: false,
        onPrimaryAction: () => unawaited(_enroll()),
      );
      return;
    }

    await _biometricService.setBiometricEnabled(true);
    unawaited(_registerDevice());
    if (!mounted) return;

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

  /// Best-effort server-side device enrolment. Failures are non-fatal: the
  /// local enrollment already succeeded.
  Future<void> _registerDevice() async {
    try {
      await _apiClient.post<dynamic>(
        Endpoints.biometricDevices,
        data: <String, dynamic>{'biometricType': _enrollmentType},
      );
    } on Exception {
      // Ignored — local enrollment stands.
    }
  }

  void _skip() {
    AppGlobals.biometricsSkipped = true;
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
      onPressed: _prompting ? null : _onContinue,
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
      onPressed: _prompting ? null : _skip,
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

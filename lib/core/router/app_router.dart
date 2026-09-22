// ignore_for_file: comment_references

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/forgot_password_otp_screen.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/phone_otp_screen.dart';
import '../../features/auth/presentation/phone_verification_screen.dart';
import '../../features/auth/presentation/session_cubit.dart';
import '../../features/auth/presentation/set_new_password_screen.dart';
import '../../features/auth/presentation/sign_up_screen.dart';
import '../../features/auth/presentation/verify_email_screen.dart';
import '../../features/biometrics/presentation/enable_biometrics_screen.dart';
import '../../features/biometrics/presentation/face_recognition_screen.dart';
import '../../features/biometrics/presentation/fingerprint_scan_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/onboarding/presentation/splash_screen.dart';
import '../../features/passcode/presentation/enter_passcode_screen.dart';
import '../../features/passcode/presentation/passcode_setup_screen.dart';
import '../config/app_globals.dart';
import '../models/session_state.dart';
import '../widgets/bonde_bottom_nav_bar.dart';
import '../widgets/bonde_scaffold.dart';
import '../widgets/error_view.dart';
import 'app_routes.dart';
import 'session_refresh_adapter.dart';

/// Creates the application [GoRouter].
///
/// Wired in [BondeApp] via `BlocProvider<SessionCubit>`. The router reads
/// the session state at redirect-time to decide the initial route.
///
/// TODO(auth): flip `_authGateEnabled` back on once login/onboarding is
/// integrated. For now the app boots straight into the authenticated shell.
const bool _authGateEnabled = false;

GoRouter createRouter(SessionCubit sessionCubit) {
  final adapter = SessionRefreshAdapter(sessionCubit);

  return GoRouter(
    navigatorKey: AppGlobals.navigatorKey,
    initialLocation: AppRoutes.splash,
    refreshListenable: adapter,
    routes: _routes,
    redirect: (context, state) {
      // Onboarding gate — applies to every authentication (fresh login and
      // cold-start restore): users whose phone is not verified are kept on the
      // phone-verification flow until it completes. Runs independently of the
      // auth gate below.
      final sessionState = sessionCubit.state;
      final location = state.matchedLocation;
      if (sessionState is SessionAuthenticated) {
        final user = sessionState.user;
        final phoneVerified = user?.isPhoneVerified ?? true;
        if (!phoneVerified &&
            !AppGlobals.phoneVerificationSkipped &&
            location != AppRoutes.phoneVerification &&
            location != AppRoutes.phoneOtp &&
            location != AppRoutes.splash &&
            location != AppRoutes.login &&
            location != AppRoutes.register) {
          return AppRoutes.phoneVerification;
        }

// Biometrics gate — runs after the phone gate: users who haven't
        // enrolled (or skipped) a biometric are shown the enrollment screen
        // before reaching the shell.
        final biometricEnabled = user?.isBiometricEnabled ?? true;
        if (phoneVerified &&
            !biometricEnabled &&
            !AppGlobals.biometricsSkipped &&
            location != AppRoutes.biometrics &&
            location != AppRoutes.faceRecognition &&
            location != AppRoutes.fingerprintScan &&
            location != AppRoutes.splash &&
            location != AppRoutes.login &&
            location != AppRoutes.register) {
          return AppRoutes.biometrics;
        }

        // Passcode gate — runs after the biometrics gate: the shell is
        // unreachable until a passcode is set (mandatory, no skip). Setup
        // refreshes the session so this redirect releases, then confirms via
        // a success sheet before routing home.
        final passcodeSet = user?.isPasscodeSet ?? true;
        if (phoneVerified &&
            biometricEnabled &&
            !passcodeSet &&
            location != AppRoutes.passcodeSetup &&
            location != AppRoutes.splash &&
            location != AppRoutes.login &&
            location != AppRoutes.register) {
          return AppRoutes.passcodeSetup;
        }
      }

      if (!_authGateEnabled) return null;
      final isAuthRoute = AppRoutes.isAuthRoute(location);

      switch (sessionState) {
        case SessionUnknown():
          return location == AppRoutes.splash ? null : AppRoutes.splash;
        case SessionLoggedOut():
          return isAuthRoute ? null : AppRoutes.login;
        case SessionAuthenticated():
          if (location == AppRoutes.splash ||
              location == AppRoutes.onboarding) {
            return AppRoutes.home;
          }
          return null;
        case SessionExpired():
          return isAuthRoute ? null : AppRoutes.login;
      }
    },
    errorBuilder: (context, state) => _ErrorScreen(route: state.uri.toString()),
  );
}

final List<RouteBase> _routes = [
  GoRoute(
    path: AppRoutes.splash,
    builder: (context, _) =>
        SplashScreen(onFinished: () => context.go(AppRoutes.onboarding)),
  ),
  GoRoute(path: AppRoutes.login, builder: (_, _) => const LoginScreen()),
  GoRoute(path: AppRoutes.register, builder: (_, _) => const SignUpScreen()),
  GoRoute(
    path: AppRoutes.verifyEmail,
    builder: (_, state) => VerifyEmailScreen(
      email: state.uri.queryParameters['email'] ?? '',
      registrationToken: state.uri.queryParameters['token'],
    ),
  ),
  GoRoute(
    path: AppRoutes.phoneVerification,
    builder: (_, _) => const PhoneVerificationScreen(),
  ),
  GoRoute(
    path: AppRoutes.phoneOtp,
    builder: (_, state) =>
        PhoneOtpScreen(phone: state.uri.queryParameters['phone'] ?? ''),
  ),
  GoRoute(
    path: AppRoutes.biometrics,
    builder: (_, _) => const EnableBiometricsScreen(),
  ),
  GoRoute(
    path: AppRoutes.faceRecognition,
    builder: (_, _) => const FaceRecognitionScreen(),
  ),
  GoRoute(
    path: AppRoutes.fingerprintScan,
    builder: (_, _) => const FingerprintScanScreen(),
  ),
  GoRoute(
    path: AppRoutes.passcodeSetup,
    builder: (_, _) => const PasscodeSetupScreen(),
  ),
  GoRoute(
    path: AppRoutes.enterPasscode,
    builder: (_, _) => const EnterPasscodeScreen(),
  ),
  GoRoute(
    path: AppRoutes.forgotPassword,
    builder: (_, _) => const ForgotPasswordScreen(),
  ),
  GoRoute(
    path: '${AppRoutes.verifyResetOtp}/:email',
    builder: (_, state) =>
        ForgotPasswordOtpScreen(email: state.pathParameters['email']!),
  ),
  GoRoute(
    path: '${AppRoutes.resetPassword}/:resetToken',
    builder: (_, state) => SetNewPasswordScreen(
      resetToken: Uri.decodeComponent(state.pathParameters['resetToken']!),
    ),
  ),
  GoRoute(
    path: AppRoutes.onboarding,
    builder: (_, _) => const OnboardingScreen(),
  ),
  StatefulShellRoute.indexedStack(
    builder: (_, _, navigationShell) =>
        _AppShell(navigationShell: navigationShell),
    branches: [
      StatefulShellBranch(
        routes: [
          GoRoute(path: AppRoutes.home, builder: (_, _) => const _HomeScreen()),
        ],
      ),
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: AppRoutes.wallet,
            builder: (_, _) => const _WalletScreen(),
          ),
        ],
      ),
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: AppRoutes.cards,
            builder: (_, _) => const _CardsScreen(),
          ),
        ],
      ),
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: AppRoutes.transactions,
            builder: (_, _) => const _TransactionsScreen(),
          ),
        ],
      ),
    ],
  ),
  GoRoute(
    path: AppRoutes.chatDetail,
    builder: (_, _) => const _ChatDetailScreen(),
  ),
  GoRoute(
    path: AppRoutes.cardDetail,
    builder: (_, _) => const _CardDetailScreen(),
  ),
  GoRoute(
    path: AppRoutes.transactionDetail,
    builder: (_, _) => const _TransactionDetailScreen(),
  ),
  GoRoute(
    path: AppRoutes.notifications,
    builder: (_, _) => const _NotificationsScreen(),
  ),
  GoRoute(path: AppRoutes.settings, builder: (_, _) => const _SettingsScreen()),
];

// ---------------------------------------------------------------------------
// Placeholder screens — will be replaced with real feature screens later.
// ---------------------------------------------------------------------------

class _HomeScreen extends StatelessWidget {
  const _HomeScreen();
  @override
  Widget build(BuildContext context) => const _Placeholder(title: 'Home');
}

class _WalletScreen extends StatelessWidget {
  const _WalletScreen();
  @override
  Widget build(BuildContext context) => const _Placeholder(title: 'Wallet');
}

class _TransactionsScreen extends StatelessWidget {
  const _TransactionsScreen();
  @override
  Widget build(BuildContext context) =>
      const _Placeholder(title: 'Transactions');
}

class _CardsScreen extends StatelessWidget {
  const _CardsScreen();
  @override
  Widget build(BuildContext context) => const _Placeholder(title: 'Cards');
}

class _ChatDetailScreen extends StatelessWidget {
  const _ChatDetailScreen();
  @override
  Widget build(BuildContext context) =>
      const _Placeholder(title: 'Chat Detail');
}

class _CardDetailScreen extends StatelessWidget {
  const _CardDetailScreen();
  @override
  Widget build(BuildContext context) =>
      const _Placeholder(title: 'Card Detail');
}

class _TransactionDetailScreen extends StatelessWidget {
  const _TransactionDetailScreen();
  @override
  Widget build(BuildContext context) =>
      const _Placeholder(title: 'Transaction Detail');
}

class _NotificationsScreen extends StatelessWidget {
  const _NotificationsScreen();
  @override
  Widget build(BuildContext context) =>
      const _Placeholder(title: 'Notifications');
}

class _SettingsScreen extends StatelessWidget {
  const _SettingsScreen();
  @override
  Widget build(BuildContext context) => const _Placeholder(title: 'Settings');
}

class _ErrorScreen extends StatelessWidget {
  const _ErrorScreen({required this.route});
  final String route;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: ErrorView(
      message: 'Page not found: $route',
      onRetry: () => context.go(AppRoutes.home),
    ),
  );
}

class _AppShell extends StatelessWidget {
  const _AppShell({required this.navigationShell});
  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: navigationShell,
    bottomNavigationBar: BondeBottomNavBar(
      currentIndex: navigationShell.currentIndex,
      onDestinationSelected: navigationShell.goBranch,
      onActionTap: () => ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Feature hub coming soon'))),
    ),
  );
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.title});
  final String title;
  @override
  Widget build(BuildContext context) => BondeScaffold(
    title: title,
    centerTitle: true,
    body: Center(
      child: Text(title, style: Theme.of(context).textTheme.headlineMedium),
    ),
  );
}

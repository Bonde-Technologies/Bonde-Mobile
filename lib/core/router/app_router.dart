// ignore_for_file: comment_references

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/approvals/presentation/approval_center_screen.dart';
import '../../features/approvals/presentation/approval_detail_screen.dart';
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
import '../../features/cards/presentation/card_activity_screen.dart';
import '../../features/cards/presentation/card_details_screen.dart';
import '../../features/cards/presentation/cards_screen.dart';
import '../../features/cards/presentation/create_card_screen.dart';
import '../../features/cards/presentation/edit_card_rules_screen.dart';
import '../../features/chats/presentation/chat_history_screen.dart';
import '../../features/chats/presentation/chat_screen.dart';
import '../../features/common/presentation/loading_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/kyc/presentation/kyc_verification_screen.dart';
import '../../features/notifications/presentation/notification_permission_screen.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/onboarding/presentation/splash_screen.dart';
import '../../features/passcode/presentation/enter_passcode_screen.dart';
import '../../features/passcode/presentation/passcode_setup_screen.dart';
import '../../features/wallet/presentation/wallet_flow_screens.dart';
import '../../features/wallet/presentation/wallet_screen.dart';
import '../config/app_globals.dart';
import '../di/di.dart';
import '../models/session_state.dart';
import '../services/ui_feedback_service.dart';
import '../widgets/bonde_bottom_nav_bar.dart';
import '../widgets/bonde_button.dart';
import '../widgets/bonde_scaffold.dart';
import '../widgets/error_view.dart';
import 'app_routes.dart';
import 'onboarding_gate.dart';
import 'session_refresh_adapter.dart';

/// Creates the application [GoRouter].
///
/// Wired in [BondeApp] via `BlocProvider<SessionCubit>`. The router reads
/// the session state at redirect-time to decide the initial route.
///
/// The auth gate is unconditional. It used to sit behind an
/// `_authGateEnabled = false` kill-switch, which short-circuited the whole
/// switch and left login/register unreachable while still reading as
/// "integrated" — nothing flagged it because no test covered the redirect.
GoRouter createRouter(SessionCubit sessionCubit) {
  final adapter = SessionRefreshAdapter(sessionCubit);

  return GoRouter(
    navigatorKey: AppGlobals.navigatorKey,
    initialLocation: AppRoutes.splash,
    refreshListenable: adapter,
    routes: _routes,
    redirect: (context, state) {
      final sessionState = sessionCubit.state;
      final location = state.matchedLocation;

      // Passcode unlock gate — runs FIRST, before onboarding.
      //
      // The user asked for the passcode to be requested before verification, so
      // this cannot sit below the step gate. It used to: the old gate was
      // suppressed whenever a verification step was outstanding, which meant a
      // restored half-onboarded user did email and phone verification first and
      // only met the passcode afterwards — the exact inversion that was asked to
      // be fixed.
      //
      // Only the session envelope is needed here, which is what makes this the
      // cheap gate: `passcodeSet` lands in stage 1, so a restored user reaches
      // `/enter-passcode` before the profile has even finished loading.
      if (sessionState is SessionAuthenticated) {
        final onEnterPasscode = location == AppRoutes.enterPasscode;
        // `/passcode-setup` is the *other* half of this decision and must not be
        // interrupted by the unlock prompt, or a user creating their passcode
        // would be dragged to the unlock screen before ever having one.
        final onPasscodeSetup = location == AppRoutes.passcodeSetup;
        final needsUnlock =
            sessionState.passcodeSet == true &&
            !sessionState.passcodeUnlocked &&
            sessionState.isRestoredSession;

        if (needsUnlock && !onEnterPasscode && !onPasscodeSetup) {
          return AppRoutes.enterPasscode;
        }
      }

      // Onboarding gate — applies to every authentication (fresh login and
      // cold-start restore). The requirements are ordered and independent, so
      // this is a single resolver rather than a chain of guards: declining one
      // optional step must not switch off the ones after it.
      //
      // Returns `null` while either hydration field is still `null` — that is
      // "not known yet", and claiming no step is the only safe reading. The auth
      // gate below parks the user on the loading screen in that case.
      final step = switch (sessionState) {
        SessionAuthenticated() => resolveOnboardingStepForSession(
          passcodeSet: sessionState.passcodeSet,
          user: sessionState.user,
        ),
        _ => null,
      };

      if (step != null &&
          !step.owns(location) &&
          location != AppRoutes.splash &&
          // The passcode screens are not owed steps — they are how the user
          // clears the first one. Gating them would loop.
          location != AppRoutes.enterPasscode &&
          location != AppRoutes.passcodeSetup &&
          // Phone verification is reached from the dashboard banner, not from a
          // redirect. An outstanding email step must not bounce the user off
          // the verification screens mid-flow.
          !kPhoneVerificationRoutes.any(
            (route) => location == route || location.startsWith('$route/'),
          ) &&
          // An authenticated user has no business on the sign-in screens. Left
          // ungated they would sit there instead of completing onboarding; the
          // auth gate below would only kick in once they moved.
          location != AppRoutes.login &&
          location != AppRoutes.register) {
        return step.location(
          email: sessionState is SessionAuthenticated
              ? sessionState.user?.email
              : null,
        );
      }

      // Auth gate — the session decides whether the shell or the sign-in flow
      // is reachable. Runs after the onboarding gate above.
      final isAuthRoute = AppRoutes.isAuthRoute(location);

      switch (sessionState) {
        case SessionUnknown():
          // Restoring from storage is still in flight; hold on splash so no
          // protected screen flashes before we know who the user is.
          return location == AppRoutes.splash || location == AppRoutes.loading
              ? null
              : AppRoutes.loading;
        case SessionLoggedOut():
        case SessionExpired():
          // `/loading` is only ever a place to wait for a decision. Once the
          // decision is "no session" there is nothing left to wait for, and
          // `isGuestRoute` would happily leave the spinner up forever.
          //
          // Straight to login, not onboarding: reaching `/loading` means a
          // session was expected, so this is a session that turned out to be
          // dead rather than a first-time visitor. Replaying the carousel to
          // someone whose account just failed to restore is the wrong send-off.
          if (location == AppRoutes.loading) {
            return AppRoutes.login;
          }
          // `isGuestRoute` covers splash, onboarding and the sign-in flow.
          // Matching on `isAuthRoute` alone bounced `/onboarding` straight back
          // to `/login`, so the carousel the splash sequence routes into could
          // never render.
          return AppRoutes.isGuestRoute(location) ? null : AppRoutes.login;
        case SessionAuthenticated():
          // Stage 1 unanswered: nothing can be decided yet. Hold the loading
          // screen, but never pull the user off a passcode screen to wait for
          // it — the unlock gate above already has what it needs to place them,
          // and `/enter-passcode` does not read the profile.
          // Whichever stage is still outstanding, waiting is only acceptable
          // somewhere the user can usefully be: the splash or the loading
          // screen, or a passcode screen — which is where they are *going*, and
          // which reads nothing from the session. Yanking someone off
          // `/enter-passcode` mid-keystroke because a background profile read
          // was slow would be indefensible, and the reverse was the original
          // bug this whole staging exercise exists to fix.
          if (sessionState.passcodeSet == null || sessionState.user == null) {
            const waitInPlace = <String>{
              AppRoutes.loading,
              AppRoutes.splash,
              AppRoutes.enterPasscode,
              AppRoutes.passcodeSetup,
              // The sign-in screens are where a fresh login waits out the same
              // two stages. The user has just submitted credentials and is
              // watching a button spinner; bouncing them to `/loading` would
              // flash a second "please wait" for work they cannot see.
              AppRoutes.login,
              AppRoutes.register,
            };
            return waitInPlace.contains(location) ? null : AppRoutes.loading;
          }
          // An authenticated user has no business on login, register or the
          // password-reset flow — send them to the shell. `isAuthRoute` is
          // prefix-matched, so this also covers /forgot-password/:email.
          //
          // Email verification is the exception: it is both an auth route and
          // an onboarding step. Bouncing it home would fight the step gate
          // above and trap the user in a redirect loop between the two.
          final ownsActiveStep = step != null && step.owns(location);
          final isEnterPasscode = location == AppRoutes.enterPasscode;
          if (location == AppRoutes.loading) {
            // Hydration finished, so the spinner is no longer waiting for
            // anything. Any owed onboarding step already returned above.
            return AppRoutes.home;
          }
          if (location == AppRoutes.splash ||
              location == AppRoutes.onboarding ||
              (isAuthRoute && !ownsActiveStep && !isEnterPasscode)) {
            return AppRoutes.home;
          }
          return null;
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
  GoRoute(path: AppRoutes.loading, builder: (_, _) => const LoadingScreen()),
  GoRoute(
    path: AppRoutes.notificationPermission,
    builder: (_, _) => const NotificationPermissionScreen(),
  ),
  StatefulShellRoute.indexedStack(
    builder: (_, _, navigationShell) =>
        _AppShell(navigationShell: navigationShell),
    branches: [
      StatefulShellBranch(
        routes: [
          GoRoute(path: AppRoutes.home, builder: (_, _) => const HomeScreen()),
        ],
      ),
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: AppRoutes.wallet,
            builder: (_, _) => const WalletScreen(),
          ),
        ],
      ),
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: AppRoutes.cards,
            builder: (_, _) => const CardsScreen(),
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
    path: AppRoutes.chat,
    builder: (_, state) => ChatScreen(
      initialQuery: state.extra is String ? state.extra as String : null,
    ),
  ),
  GoRoute(
    path: AppRoutes.chatHistory,
    builder: (_, _) => const ChatHistoryScreen(),
  ),
  GoRoute(
    path: AppRoutes.chatDetail,
    builder: (_, state) => ChatScreen(chatId: state.pathParameters['chatId']!),
  ),
  GoRoute(
    path: AppRoutes.cardTransactions,
    builder: (_, state) =>
        CardActivityScreen.transactions(cardId: state.pathParameters['id']!),
  ),
  GoRoute(
    path: AppRoutes.cardHistory,
    builder: (_, state) =>
        CardActivityScreen.history(cardId: state.pathParameters['id']!),
  ),
  GoRoute(
    path: AppRoutes.editCardRules,
    builder: (_, state) =>
        EditCardRulesScreen(cardId: state.pathParameters['id']!),
  ),
  GoRoute(
    path: AppRoutes.cardDetail,
    builder: (_, state) =>
        CardDetailsScreen(cardId: state.pathParameters['id']!),
  ),
  GoRoute(
    path: AppRoutes.transactionDetail,
    builder: (_, _) => const _TransactionDetailScreen(),
  ),
  GoRoute(
    path: AppRoutes.notifications,
    builder: (_, _) => const NotificationsScreen(),
  ),
  GoRoute(
    path: AppRoutes.fundWallet,
    builder: (_, _) => const FundWalletScreen(),
  ),
  GoRoute(
    path: AppRoutes.withdrawWallet,
    builder: (_, _) => const WithdrawScreen(),
  ),
  GoRoute(
    path: AppRoutes.createCard,
    builder: (_, _) => const CreateCardScreen(),
  ),
  GoRoute(
    path: AppRoutes.approvals,
    builder: (_, _) => const ApprovalCenterScreen(),
  ),
  GoRoute(
    path: AppRoutes.approvalDetail,
    builder: (_, state) =>
        ApprovalDetailScreen(approvalId: state.pathParameters['id']!),
  ),
  GoRoute(
    path: AppRoutes.kycVerification,
    builder: (_, _) => const KycVerificationScreen(),
  ),
  GoRoute(path: AppRoutes.settings, builder: (_, _) => const _SettingsScreen()),
];

// ---------------------------------------------------------------------------
// Placeholder screens — will be replaced with real feature screens later.
// ---------------------------------------------------------------------------

class _TransactionsScreen extends StatelessWidget {
  const _TransactionsScreen();
  @override
  Widget build(BuildContext context) =>
      const _Placeholder(title: 'Transactions');
}

class _TransactionDetailScreen extends StatelessWidget {
  const _TransactionDetailScreen();
  @override
  Widget build(BuildContext context) =>
      const _Placeholder(title: 'Transaction Detail');
}

class _SettingsScreen extends StatefulWidget {
  const _SettingsScreen();

  @override
  State<_SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<_SettingsScreen> {
  bool _signingOut = false;

  Future<void> _signOut() async {
    setState(() => _signingOut = true);
    // No navigation call here: clearing the session flips the auth gate, which
    // redirects to /login on its own.
    await context.read<SessionCubit>().logout();
    if (mounted) setState(() => _signingOut = false);
  }

  @override
  Widget build(BuildContext context) => BondeScaffold(
    title: 'Settings',
    centerTitle: true,
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: BondeButton.outlined(
          // The only reachable logout affordance until the settings feature
          // lands. Without it `SessionCubit.logout()` had no dispatcher, so a
          // signed-in user could never end their own session.
          onPressed: _signingOut ? null : _signOut,
          isLoading: _signingOut,
          label: 'Sign out',
        ),
      ),
    ),
  );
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
      onActionTap: () =>
          getIt<UiFeedbackService>().showSnackBar('Feature hub coming soon'),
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

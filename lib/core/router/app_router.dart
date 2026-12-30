import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../features/approvals/presentation/approval_action_owner.dart';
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
import '../../features/biometrics/presentation/widgets/biometric_scan_screen.dart';
import '../../features/cards/presentation/card_activity_screen.dart';
import '../../features/cards/presentation/card_details_screen.dart';
import '../../features/cards/presentation/cards_screen.dart';
import '../../features/cards/presentation/create_card_screen.dart';
import '../../features/cards/presentation/edit_card_rules_screen.dart';
import '../../features/chats/presentation/chat_history_screen.dart';
import '../../features/chats/presentation/chat_screen.dart';
import '../../features/chats/presentation/service_orders_screen.dart';
import '../../features/common/presentation/loading_screen.dart';
import '../../features/finance/finance_setup_screen.dart';
import '../../features/finance/kyc_entry_screen.dart';
import '../../features/home/presentation/home_cubit.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/notifications/presentation/notification_permission_screen.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/onboarding/presentation/session_splash_screen.dart';
import '../../features/passcode/presentation/enter_passcode_screen.dart';
import '../../features/passcode/presentation/passcode_setup_screen.dart';
import '../../features/profile/presentation/billing_screens.dart';
import '../../features/profile/presentation/email_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/profile/presentation/saved_addresses_screen.dart';
import '../../features/profile/presentation/security_screens.dart';
import '../../features/profile/presentation/settings_screens.dart';
import '../../features/profile/presentation/support_screens.dart';
import '../../features/transactions/presentation/transaction_detail_screen.dart';
import '../../features/transactions/presentation/transaction_receipt_screen.dart';
import '../../features/transactions/presentation/transactions_screen.dart';
import '../../features/wallet/presentation/wallet_flow_screens.dart';
import '../../features/wallet/presentation/wallet_screen.dart';
import '../config/app_globals.dart';
import '../di/di.dart';
import '../models/session_state.dart';
import '../widgets/bonde_bottom_nav_bar.dart';
import '../widgets/error_view.dart';
import 'app_routes.dart';
import 'onboarding_gate.dart';
import 'public_app_links.dart';
import 'session_branch.dart';
import 'session_destination.dart';
import 'session_refresh_adapter.dart';
// ignore_for_file: comment_references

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
  final destination = SessionDestination();

  return GoRouter(
    navigatorKey: AppGlobals.navigatorKey,
    initialLocation: AppRoutes.splash,
    refreshListenable: adapter,
    routes: _routes,
    redirect: (context, state) {
      // Normalize public ingress before any route/session decision. Keep this
      // synchronous so session refreshes retain the established redirect flow.
      if (state.uri.hasScheme || state.uri.hasAuthority) {
        final path = PublicAppLinks.destination(state.uri);
        if (path == null) destination.clear();
        return path ?? AppRoutes.unavailableLink;
      }
      final sessionState = sessionCubit.state;
      final location = state.matchedLocation;
      destination.observe(sessionState, sessionCubit.enrollmentRevision);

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
        if (sessionState.passcodeSet == null &&
            location == AppRoutes.enterPasscode) {
          return AppRoutes.home;
        }
        // A stale unlock route must never ask for a PIN that does not exist.
        if (sessionState.passcodeSet == false &&
            location == AppRoutes.enterPasscode) {
          return AppRoutes.passcodeSetup;
        }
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
          destination.remember(
            state.uri,
            sessionState,
            sessionCubit.enrollmentRevision,
          );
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
      // Home renders its skeleton until those checks resolve.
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
        destination.remember(
          state.uri,
          sessionState,
          sessionCubit.enrollmentRevision,
        );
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
          destination.remember(
            state.uri,
            sessionState,
            sessionCubit.enrollmentRevision,
          );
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
          // Open Home immediately after login. Its session-aware shell renders
          // skeletons until the checks resolve, before reading any cached data.
          // Passcode screens remain uninterrupted; other protected routes must
          // still wait for the same gates before becoming available.
          if (sessionState.passcodeSet == null || sessionState.user == null) {
            const waitInPlace = <String>{
              AppRoutes.home,
              AppRoutes.enterPasscode,
              AppRoutes.passcodeSetup,
            };
            destination.remember(
              state.uri,
              sessionState,
              sessionCubit.enrollmentRevision,
            );
            return waitInPlace.contains(location) ? null : AppRoutes.home;
          }
          // An authenticated user has no business on login, register or the
          // password-reset flow — send them to the shell. `isAuthRoute` is
          // prefix-matched, so this also covers /forgot-password/:email.
          //
          // Email verification is the exception: it is both an auth route and
          // an onboarding step. Bouncing it home would fight the step gate
          // above and trap the user in a redirect loop between the two.
          final resume = destination.take(
            sessionState,
            sessionCubit.enrollmentRevision,
            location: location,
          );
          if (resume != null && resume != location) return resume;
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
    errorBuilder: (context, state) => const _ErrorScreen(),
  );
}

final List<RouteBase> _routes = [
  GoRoute(
    path: AppRoutes.unavailableLink,
    builder: (_, _) => const _ErrorScreen(),
  ),
  GoRoute(
    path: '/app/services/:orderId',
    builder: (_, state) => ServiceOrdersScreen(
      key: ValueKey(state.pathParameters['orderId']),
      orderId: state.pathParameters['orderId'],
    ),
  ),
  GoRoute(
    path: AppRoutes.splash,
    builder: (context, _) => const SessionSplashScreen(),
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
    builder: (_, state) => PhoneVerificationScreen(
      initialPhone: state.uri.queryParameters['phone'],
    ),
  ),
  GoRoute(
    path: AppRoutes.phoneOtp,
    builder: (_, state) =>
        PhoneOtpScreen(phone: state.uri.queryParameters['phone'] ?? ''),
  ),
  GoRoute(
    path: AppRoutes.deviceBiometrics,
    builder: (_, _) =>
        const BiometricScanScreen(method: BiometricScanMethod.device),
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
    builder: (_, _) => const EnterPasscodeScreen(
      reason: 'Enter your passcode to unlock Bonde',
    ),
  ),
  GoRoute(
    path: AppRoutes.forgotPassword,
    builder: (_, state) =>
        ForgotPasswordScreen(initialEmail: state.uri.queryParameters['email']),
  ),
  GoRoute(
    path: '${AppRoutes.verifyResetOtp}/:email',
    builder: (_, state) =>
        ForgotPasswordOtpScreen(email: state.pathParameters['email']!),
  ),
  GoRoute(
    path: '${AppRoutes.resetPassword}/:resetToken',
    builder: (_, state) =>
        SetNewPasswordScreen(resetToken: state.pathParameters['resetToken']!),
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
          GoRoute(
            path: AppRoutes.home,
            builder: (_, _) => const SessionBranch(child: SessionHomeScreen()),
          ),
        ],
      ),
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: AppRoutes.wallet,
            builder: (_, _) => const SessionBranch(child: WalletScreen()),
          ),
        ],
      ),
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: AppRoutes.cards,
            builder: (_, _) => const SessionBranch(child: CardsScreen()),
          ),
        ],
      ),
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: AppRoutes.transactions,
            builder: (_, _) => const SessionBranch(child: TransactionsScreen()),
          ),
        ],
      ),
    ],
  ),
  GoRoute(
    path: AppRoutes.chat,
    builder: (_, state) => ChatScreen(
      key: state.pageKey,
      initialQuery: state.extra is String ? state.extra as String : null,
      initialAction: state.extra is ChatEntryRequest
          ? (state.extra as ChatEntryRequest).action
          : state.extra is ChatEntryAction
          ? state.extra as ChatEntryAction
          : null,
      initialDraft: state.extra is ChatEntryRequest
          ? (state.extra as ChatEntryRequest).draft
          : null,
    ),
  ),
  GoRoute(
    path: AppRoutes.chatHistory,
    builder: (_, _) => const ChatHistoryScreen(),
  ),
  GoRoute(
    path: AppRoutes.chatDetail,
    builder: (_, state) => ChatScreen(
      key: ValueKey(state.pathParameters['chatId']),
      chatId: state.pathParameters['chatId']!,
      conversationTitle: state.extra is String ? state.extra as String : null,
    ),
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
    builder: (_, state) => CardDetailsScreen(
      key: ValueKey(state.pathParameters['id']),
      cardId: state.pathParameters['id']!,
    ),
  ),
  GoRoute(
    path: AppRoutes.transactionReceipt,
    builder: (_, state) => TransactionReceiptScreen(
      key: ValueKey(state.pathParameters['id']),
      transactionId: state.pathParameters['id']!,
    ),
  ),
  GoRoute(
    path: AppRoutes.transactionDetail,
    builder: (_, state) => TransactionDetailScreen(
      key: ValueKey(state.pathParameters['id']),
      transactionId: state.pathParameters['id']!,
    ),
  ),
  GoRoute(
    path: AppRoutes.notifications,
    builder: (_, _) => const NotificationsScreen(),
  ),
  GoRoute(
    path: AppRoutes.bankingActivity,
    builder: (_, _) => const FinanceSetupScreen(),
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
    path: AppRoutes.cardHistoryOverview,
    builder: (_, _) => const CardsScreen(historyMode: true),
  ),
  GoRoute(path: AppRoutes.cardPlan, builder: (_, _) => const PlanScreen()),
  GoRoute(
    path: AppRoutes.approvals,
    builder: (_, _) => const ApprovalCenterScreen(),
  ),
  GoRoute(
    path: AppRoutes.approvalDetail,
    builder: (_, state) => ApprovalDetailScreen(
      key: ValueKey(state.pathParameters['id']),
      approvalId: state.pathParameters['id']!,
    ),
  ),
  GoRoute(
    path: AppRoutes.kycVerification,
    builder: (_, _) => const KycEntryScreen(),
  ),
  GoRoute(path: AppRoutes.profile, builder: (_, _) => const ProfileScreen()),
  GoRoute(
    path: '${AppRoutes.profile}/edit',
    builder: (_, _) => const ProfileScreen(edit: true),
  ),
  GoRoute(
    path: '${AppRoutes.profile}/security',
    builder: (_, _) => const SecurityScreen(),
  ),
  GoRoute(
    path: '${AppRoutes.profile}/password',
    builder: (_, _) => const PasswordScreen(),
  ),
  GoRoute(
    path: '${AppRoutes.profile}/passcode',
    builder: (_, _) => const ChangePasscodeScreen(),
  ),
  GoRoute(
    path: '${AppRoutes.profile}/sessions',
    builder: (_, _) => const SessionsScreen(),
  ),
  for (final section in ['notifications', 'appearance', 'language'])
    GoRoute(
      path: '${AppRoutes.profile}/$section',
      builder: (_, _) => section == 'language'
          ? const LanguageRegionScreen()
          : PreferencesScreen(section: section),
    ),
  GoRoute(
    path: '${AppRoutes.profile}/email',
    builder: (_, _) => const EmailScreen(),
  ),
  GoRoute(
    path: '${AppRoutes.profile}/support',
    builder: (_, _) => const SupportScreen(),
  ),
  GoRoute(
    path: '${AppRoutes.profile}/support/:ticketId',
    builder: (_, state) => SupportTicketScreen(
      key: ValueKey(state.pathParameters['ticketId']),
      id: state.pathParameters['ticketId']!,
    ),
  ),
  GoRoute(
    path: '${AppRoutes.profile}/about',
    builder: (_, _) => const AboutScreen(),
  ),
  GoRoute(
    path: '${AppRoutes.profile}/plan',
    builder: (_, _) => const PlanScreen(),
  ),
  GoRoute(
    path: '${AppRoutes.profile}/upgrade',
    builder: (_, state) => UpgradeScreen(
      annual: state.uri.queryParameters['interval'] == 'annual',
    ),
  ),
  GoRoute(
    path: '${AppRoutes.profile}/billing',
    builder: (_, _) => const BillingScreen(),
  ),
  GoRoute(
    path: '${AppRoutes.profile}/credits',
    builder: (_, _) => const CreditsScreen(),
  ),
  GoRoute(
    path: '${AppRoutes.profile}/buy-credits',
    builder: (_, _) => const CreditPacksScreen(),
  ),
  GoRoute(
    path: '${AppRoutes.profile}/payment-methods',
    builder: (_, _) => const BillingPaymentMethodsScreen(),
  ),
  GoRoute(
    path: '${AppRoutes.profile}/billing-history',
    builder: (_, _) => const BillingHistoryScreen(),
  ),
  GoRoute(
    path: '${AppRoutes.profile}/purchase/:productId',
    builder: (_, state) => PurchaseScreen(
      productId: state.pathParameters['productId']!,
      consent: state.uri.queryParameters['consent'] == 'true',
    ),
  ),
  GoRoute(
    path: AppRoutes.savedAddresses,
    builder: (_, _) => const SavedAddressesScreen(),
  ),
  GoRoute(path: AppRoutes.settings, builder: (_, _) => const SettingsScreen()),
];

// ---------------------------------------------------------------------------
// Route fallback and authenticated tab shell.
// ---------------------------------------------------------------------------

class _ErrorScreen extends StatelessWidget {
  const _ErrorScreen();
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: SingleChildScrollView(
        child: ErrorView(
          message: 'This page is unavailable. Return to Home to continue.',
          onRetry: () => context.go(AppRoutes.home),
        ),
      ),
    ),
  );
}

class _AppShell extends StatefulWidget {
  const _AppShell({required this.navigationShell});
  final StatefulNavigationShell navigationShell;

  @override
  State<_AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<_AppShell> {
  bool _openingChat = false;
  bool _tabPending = false;
  bool _canNavigate(int revision, String? account) {
    if (!mounted ||
        _openingChat ||
        _tabPending ||
        ModalRoute.of(context)?.isCurrent != true) {
      return false;
    }
    final session = context.read<SessionCubit>();
    final state = session.state;
    return session.enrollmentRevision == revision &&
        state is SessionAuthenticated &&
        state.user?.id == account &&
        account != null &&
        state.user?.isEmailVerified == true &&
        state.passcodeSet == true &&
        (!state.isRestoredSession || state.passcodeUnlocked) &&
        (WidgetsBinding.instance.lifecycleState == null ||
            WidgetsBinding.instance.lifecycleState ==
                AppLifecycleState.resumed);
  }

  Future<void> _openChat(int revision, String? account) async {
    if (!_canNavigate(revision, account)) return;
    _openingChat = true;
    try {
      await context.push<Object?>(AppRoutes.chat);
    } finally {
      if (mounted) _openingChat = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final sessionOwner = context.read<SessionCubit>();
    final revision = sessionOwner.enrollmentRevision;
    final state = sessionOwner.state;
    final account = state is SessionAuthenticated ? state.user?.id : null;
    return Scaffold(
      body: widget.navigationShell,
      bottomNavigationBar: MediaQuery.viewInsetsOf(context).bottom > 0
          ? null
          : BondeBottomNavBar(
              currentIndex: widget.navigationShell.currentIndex,
              onDestinationSelected: (index) {
                if (!_canNavigate(revision, account)) return;
                FocusManager.instance.primaryFocus?.unfocus();
                _tabPending = true;
                WidgetsBinding.instance.addPostFrameCallback(
                  (_) => _tabPending = false,
                );
                WidgetsBinding.instance.scheduleFrame();
                widget.navigationShell.goBranch(index);
                final session = context.read<SessionCubit>().state;
                if (index == 0 &&
                    session is SessionAuthenticated &&
                    session.passcodeSet == true &&
                    session.user?.isEmailVerified == true &&
                    (!session.isRestoredSession || session.passcodeUnlocked) &&
                    getIt<HomeCubit>().state is HomeLoaded) {
                  unawaited(
                    getIt<HomeCubit>().load(accountId: session.user!.id),
                  );
                }
              },
              onActionTap: () => _openChat(revision, account),
            ),
    );
  }
}

/// Central navigation action only exposes destinations implemented in the app.
Future<void> showFeatureHub(BuildContext context) async {
  final router = GoRouter.of(context);
  final owner = ApprovalActionOwner(context);
  try {
    if (!owner.active) return;
    final destination = await owner.navigate(
      () => showModalBottomSheet<String>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (context) => SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Quick actions',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                ),
                for (final item in const [
                  (
                    'Create a card',
                    Icons.credit_card_outlined,
                    AppRoutes.createCard,
                  ),
                  (
                    'Approvals',
                    Icons.verified_user_outlined,
                    AppRoutes.approvals,
                  ),
                  (
                    'Notifications',
                    Icons.notifications_outlined,
                    AppRoutes.notifications,
                  ),
                  ('Profile', Icons.person_outline, AppRoutes.profile),
                  ('Settings', Icons.tune, AppRoutes.settings),
                ])
                  ListTile(
                    leading: Icon(item.$2),
                    title: Text(item.$1),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.pop(context, item.$3),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    if (destination != null && owner.active) {
      await owner.navigate(() => router.push<void>(destination));
    }
  } finally {
    owner.dispose();
  }
}

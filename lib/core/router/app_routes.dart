/// Central route constants used by GoRouter and `context.go()`/`push()`.
abstract final class AppRoutes {
  static const bankingActivity = '/banking-activity';
  // Auth / entry
  static const splash = '/';
  static const unavailableLink = '/link-unavailable';
  static const login = '/login';
  static const register = '/register';
  static const verifyEmail = '/verify-email';
  static const forgotPassword = '/forgot-password';
  static const verifyResetOtp = '/verify-reset-otp';
  static const resetPassword = '/reset-password';

  // Session-required onboarding (phone verification)
  static const phoneVerification = '/phone-verification';
  static const phoneOtp = '/phone-otp';

  // Session-required onboarding (biometrics enrollment)
  static const biometrics = '/biometrics';
  static const faceRecognition = '/face-recognition';
  static const deviceBiometrics = '/device-biometrics';
  static const fingerprintScan = '/fingerprint-scan';

  // Session-required onboarding (passcode)
  static const passcodeSetup = '/passcode-setup';
  static const enterPasscode = '/enter-passcode';

  static const onboarding = '/onboarding';

  /// Full-screen loading state while bootstrapping the session.
  static const loading = '/loading';

  // Authenticated shell
  static const appShell = '/app';
  static const home = '$appShell/home';
  static const wallet = '$appShell/wallet';
  static const transactions = '$appShell/transactions';
  static const cards = '$appShell/cards';
  static const profile = '$appShell/profile';

  // Details / secondary
  static const chat = '$appShell/chat';
  static const chatHistory = '$appShell/chat-history';
  static const chatDetail = '$appShell/chat/:chatId';
  static const cardDetail = '$appShell/cards/:id';
  static const cardTransactions = '$appShell/cards/:id/transactions';
  static const cardHistory = '$appShell/cards/:id/history';
  static const editCardRules = '$appShell/cards/:id/edit-rules';
  static const transactionReceipt = '$appShell/transactions/:id/receipt';
  static const transactionDetail = '$appShell/transactions/:id';
  static const notifications = '$appShell/notifications';
  static const savedAddresses = '$profile/addresses';
  static const settings = '$appShell/settings';
  static const approvalDetail = '$appShell/approvals/:id';

  /// Pre-prompt shown when the bell is tapped and notifications are off.
  ///
  /// Deliberately *not* under [appShell]: it is a full-screen decision with no
  /// bottom nav bar, and both of its answers leave via `go(AppRoutes.notifications)`.
  static const notificationPermission = '/notification-permission';

  // Quick-action destinations from the home screen.
  static const withdrawWallet = '$appShell/withdraw';
  static const fundWallet = '$appShell/fund-wallet';
  static const createCard = '$appShell/create-card';
  static const cardHistoryOverview = '$appShell/card-history';
  static const cardPlan = '$appShell/card-plan';
  static const approvals = '$appShell/approvals';

  /// Flutterwave BVN and linked-bank verification reached from the home verification
  /// banner.
  static const kycVerification = '$appShell/kyc';

  /// Routes reachable without a session.
  static const authRoutes = <String>[
    login,
    register,
    verifyEmail,
    forgotPassword,
    verifyResetOtp,
    resetPassword,
  ];

  /// Routes a signed-out visitor may land on.
  ///
  /// [authRoutes] alone is not enough: the splash sequence finishes by routing
  /// to [onboarding], and onboarding is deliberately not an auth route. Because
  /// the logged-out redirect falls through to `/login` for anything outside
  /// `authRoutes`, omitting it here made the carousel unreachable — splash went
  /// straight to login and the screen never rendered.
  static const guestRoutes = <String>[
    splash,
    onboarding,
    loading,
    unavailableLink,
    ...authRoutes,
  ];

  /// Whether a signed-out visitor is allowed to stay on [location].
  ///
  /// Prefix-matched so the parameterized reset routes (`/reset-password/:token`,
  /// `/forgot-password/:email`) keep working.
  static bool isGuestRoute(String location) =>
      guestRoutes.any((r) => location == r || location.startsWith('$r/'));

  static bool isAuthRoute(String location) =>
      authRoutes.any((r) => location == r || location.startsWith('$r/'));
}

/// An explicit Home composer action to open after chat initialization.
enum ChatEntryAction { attachment, voice }

/// Helper builders for parameterized detail routes.
extension AppRouteArgs on String {
  /// `/app/cards/:id` + id → `/app/cards/123`
  String withArg(String arg) => replaceFirst(':id', arg);

  /// `/app/chat/:chatId` + id → `/app/chat/123`
  String withChatArg(String chatId) => replaceFirst(':chatId', chatId);
}

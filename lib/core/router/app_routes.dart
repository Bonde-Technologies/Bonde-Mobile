/// Central route constants used by GoRouter and `context.go()`/`push()`.
abstract final class AppRoutes {
  // Auth / entry
  static const splash = '/';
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
  static const fingerprintScan = '/fingerprint-scan';

  // Session-required onboarding (passcode)
  static const passcodeSetup = '/passcode-setup';
  static const enterPasscode = '/enter-passcode';

  static const onboarding = '/onboarding';

  // Authenticated shell
  static const appShell = '/app';
  static const home = '$appShell/home';
  static const wallet = '$appShell/wallet';
  static const transactions = '$appShell/transactions';
  static const cards = '$appShell/cards';
  static const profile = '$appShell/profile';

  // Details / secondary
  static const chatDetail = '$appShell/chat/:chatId';
  static const cardDetail = '$appShell/cards/:id';
  static const transactionDetail = '$appShell/transactions/:id';
  static const notifications = '$appShell/notifications';
  static const settings = '$appShell/settings';

  // Quick-action destinations from the home screen. These are placeholders
  // until the wallet, card-creation and approvals features land.
  static const fundWallet = '$appShell/fund-wallet';
  static const createCard = '$appShell/create-card';
  static const approvals = '$appShell/approvals';

  /// Routes reachable without a session.
  static const authRoutes = <String>[
    login,
    register,
    verifyEmail,
    forgotPassword,
    verifyResetOtp,
    resetPassword,
  ];

  static bool isAuthRoute(String location) =>
      authRoutes.any((r) => location == r || location.startsWith('$r/'));
}

/// Helper builders for parameterized detail routes.
extension AppRouteArgs on String {
  /// `/app/cards/:id` + id → `/app/cards/123`
  String withArg(String arg) => replaceFirst(':id', arg);

  /// `/app/chat/:chatId` + id → `/app/chat/123`
  String withChatArg(String chatId) => replaceFirst(':chatId', chatId);
}

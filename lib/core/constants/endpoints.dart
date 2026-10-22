/// REST endpoints consumed by the mobile app. Relative to the configured
/// base URL (e.g. `http://localhost:3001/api`).
abstract final class Endpoints {
  static const _base = '';

  // Auth
  static const authRegister = '$_base/auth/register';
  static const authVerifyEmail = '$_base/auth/verify-email';
  static const authResendVerificationOtp =
      '$_base/auth/resend-verification-otp';
  static const authLogin = '$_base/auth/login';
  static const authLoginMfa = '$_base/auth/login/mfa';
  static const authRefresh = '$_base/auth/refresh';
  static const authLogout = '$_base/auth/logout';
  static const authForgotPassword = '$_base/auth/forgot-password';
  static const authVerifyResetOtp = '$_base/auth/verify-reset-otp';
  static const authResetPassword = '$_base/auth/reset-password';
  static const authMe = '$_base/auth/me';

  /// Public auth failures must never rotate or clear an existing session.
  static bool isPublicAuth(String path) {
    final normalized = Uri.parse(path).path.replaceFirst(RegExp(r'^/api'), '');
    return const {
      authRegister,
      authVerifyEmail,
      authResendVerificationOtp,
      authLogin,
      authLoginMfa,
      authRefresh,
      authForgotPassword,
      authVerifyResetOtp,
      authResetPassword,
    }.contains(normalized);
  }

  // Profile / OTP
  static const profile = '$_base/profile';
  static const otpSend = '$_base/otp/send';
  static const otpVerify = '$_base/otp/verify';

  // Notifications
  static const notifications = '$_base/notifications';
  static String notificationRead(String id) => '$_base/notifications/$id/read';
  static const notificationsReadAll = '$_base/notifications/read-all';

  /// Records a decision on a single approval (`PATCH /approvals/:id`).
  static String approval(String id) => '$_base/approvals/$id';

  // Wallet / account / funding
  static const account = '$_base/account';
  static const wallet = '$_base/wallet';
  static const walletDepositAccount = '$_base/wallet/deposit-account';
  static const walletBankAccounts = '$_base/wallet/bank-accounts';
  static const walletBudget = '$_base/wallet/budget';
  static String walletTransactionCategory(String id) =>
      '$_base/wallet/transactions/$id/category';
  static const walletBanks = '$_base/wallet/banks';
  static const walletResolveAccount = '$_base/wallet/resolve-account';
  static const walletWithdrawals = '$_base/wallet/withdrawals';

  // Cards
  static const cards = '$_base/cards';
  static String card(String id) => '$_base/cards/$id';
  static String cardCredentials(String id) => '$_base/cards/$id/credentials';
  static String cardPause(String id) => '$_base/cards/$id/pause';
  static String cardResume(String id) => '$_base/cards/$id/resume';
  static String cardLimit(String id) => '$_base/cards/$id/limit';
  static String cardRules(String id) => '$_base/cards/$id/rules';
  static String cardTransactions(String id) => '$_base/cards/$id/transactions';
  static String cardHistory(String id) => '$_base/cards/$id/history';
  static String cardMerchants(String id) => '$_base/cards/$id/merchants';
  static String cardLocks(String id) => '$_base/cards/$id/locks';
  static String cardCategories(String id) => '$_base/cards/$id/categories';
  static String cardFund(String id) => '$_base/cards/$id/fund';
  static String cardWithdraw(String id) => '$_base/cards/$id/withdraw';
  static String cardCancel(String id) => '$_base/cards/$id/cancel';
  static String cardSyncTransactions(String id) =>
      '$_base/cards/$id/transactions/sync';

  // Transactions / approvals / thresholds
  static const transactions = '$_base/transactions';

  /// Bounded, unpaginated feed used by the home screen activity list.
  /// Returns a plain JSON array rather than the pagination envelope.
  static const transactionsRecent = '$_base/transactions/recent';
  static String transaction(String id) => '$_base/transactions/$id';
  static const approvals = '$_base/approvals';
  static const thresholds = '$_base/thresholds';

  // Chats
  static const chats = '$_base/chats';
  static String chatRespond(String chatId) => '$_base/chats/$chatId/respond';
  static String chatItemDecision(
    String chatId,
    String messageId,
    String itemId,
  ) => '$_base/chats/$chatId/messages/$messageId/items/$itemId/decision';
  static String chatCheckout(String chatId, String messageId, String itemId) =>
      '$_base/chats/$chatId/messages/$messageId/items/$itemId/checkout';
  static String chatMessages(String chatId) => '$_base/chats/$chatId/messages';

  // Biometrics
  static const biometricDevices = '$_base/biometric-devices';

  // Identity verification (BVN / NIN)
  static const kyc = '$_base/kyc';
  static const kycVerify = '$_base/kyc/verify';

  // Passcode
  static const passcode = '$_base/passcode';
  static const passcodeValidate = '$_base/passcode/validate';

  // Audit
  static const auditLogs = '$_base/audit-logs';

  // Storage
  static const storageUploadUrl = '$_base/storage/upload-url';
  static const storageSignedUrl = '$_base/storage/signed-url';
}

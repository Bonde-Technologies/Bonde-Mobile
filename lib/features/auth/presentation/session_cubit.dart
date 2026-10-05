import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/config/app_globals.dart';
import '../../../core/constants/endpoints.dart';
import '../../../core/di/di.dart';
import '../../../core/models/session_state.dart';
import '../../../core/network/api_client.dart';
import '../../../core/services/biometric_service.dart';
import '../../../core/storage/token_storage.dart';
import '../../passcode/data/passcode_repository.dart';

/// Bootstraps and manages the global authentication session.
///
/// On startup: restores session from [TokenStorage] → emits
/// `authenticated` or `loggedOut`. Listens for token expiry events
/// pushed by the refresh interceptor.
class SessionCubit extends Cubit<SessionState> {
  SessionCubit({required this._tokenStorage, required this._apiClient})
    : super(const SessionState.unknown()) {
    _restoreSession();
  }

  final TokenStorage _tokenStorage;
  final ApiClient _apiClient;

  /// Profile hydration attempts before giving up and failing closed.
  static const int _maxHydrationAttempts = 3;

  /// Backoff between hydration attempts. An expired access token on a cold
  /// start is normal — the refresh interceptor renews it on the first request —
  /// so a transient 401 deserves a retry rather than a lockout screen.
  static const Duration _hydrationRetryDelay = Duration(milliseconds: 400);

  // ---- commands from UI / interceptors ----

  Future<void> restoreSession() => _restoreSession();

  /// Called after a successful login/register to persist + emit the session.
  Future<void> onAuthSuccess({
    required String accessToken,
    required String refreshToken,
    required DateTime expiry,
    AuthUserData? user,
  }) async {
    await _tokenStorage.saveTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
      expiry: expiry,
    );
    // Emit before the fetch. This used to rely on `_fetchAndEmitUser` finding
    // an already-authenticated state to overwrite — which is never true on a
    // cold login, so the cubit stayed `loggedOut` after a successful sign-in
    // and the auth gate bounced the user straight back to /login. The user
    // fetch then re-emits with the hydrated profile.
    emit(
      SessionState.authenticated(
        session: AuthSessionData(
          accessToken: accessToken,
          refreshToken: refreshToken,
          expiry: expiry,
        ),
        user: user,
        passcodeUnlocked: true,
        isRestoredSession: false,
      ),
    );
    await _fetchAndEmitUser(accessToken: accessToken, seed: user);
  }

  /// Clears storage and emits `loggedOut`.
  ///
  /// The server-side revoke is best-effort: the local session is torn down
  /// even when the call fails, because stranding the user in a half
  /// signed-out state is worse than a provider session lingering until it
  /// expires on its own.
  Future<void> logout() async {
    try {
      await _apiClient.post<dynamic>(Endpoints.authLogout);
    } on Exception {
      // Best-effort — always fall through to the local teardown.
    }
    await _endSession(const SessionState.loggedOut());
  }

  /// Invoked by the refresh interceptor when the session is unrecoverable.
  Future<void> onSessionExpired() async =>
      _endSession(const SessionState.sessionExpired());

  /// Invoked by the refresh interceptor after new tokens are persisted.
  ///
  /// Without this the in-memory [AuthSessionData] keeps the pre-refresh
  /// tokens, so `expiry` never advances and `isExpired` latches true even
  /// though every request is succeeding.
  Future<void> onTokensRefreshed() async {
    final current = state;
    if (current is! SessionAuthenticated) return;

    final accessToken = await _tokenStorage.readAccessToken();
    final refreshToken = await _tokenStorage.readRefreshToken();
    final expiry = await _tokenStorage.readExpiry();
    if (accessToken == null || refreshToken == null || expiry == null) return;

    emit(
      SessionState.authenticated(
        session: AuthSessionData(
          accessToken: accessToken,
          refreshToken: refreshToken,
          expiry: expiry,
        ),
        user: current.user,
        passcodeUnlocked: current.passcodeUnlocked,
        isRestoredSession: current.isRestoredSession,
      ),
    );
  }

  /// Shared teardown for logout and expiry.
  Future<void> _endSession(SessionState next) async {
    await _tokenStorage.clearAll();
    // pendingAutoLogin holds a plaintext password across the register →
    // verify-email → auto-login handoff. It must never outlive the session.
    AppGlobals.pendingAutoLogin = null;
    AppGlobals.phoneVerificationSkipped = false;
    AppGlobals.biometricsSkipped = false;
    emit(next);
  }

  // ---- internals ----

  Future<void> _restoreSession() async {
    try {
      final accessToken = await _tokenStorage.readAccessToken();
      final refreshToken = await _tokenStorage.readRefreshToken();
      final expiry = await _tokenStorage.readExpiry();

      if (accessToken == null || refreshToken == null || expiry == null) {
        emit(const SessionState.loggedOut());
        return;
      }

      final session = AuthSessionData(
        accessToken: accessToken,
        refreshToken: refreshToken,
        expiry: expiry,
      );

      // Emit first so the router can unblock, then hydrate the user. The
      // previous version skipped the fetch when the stored token had already
      // expired, which left `user == null` — and every onboarding gate reads
      // `user?.x ?? true`, so an expired cold start skipped phone, biometric
      // and passcode enrolment entirely. An expired access token is normal on
      // a cold start: the refresh interceptor silently renews it on the first
      // request, and `_fetchAndEmitUser` rides along on that request.
      emit(
        SessionState.authenticated(
          session: session,
          isRestoredSession: true,
          passcodeUnlocked: false,
        ),
      );
      unawaited(_fetchAndEmitUser(accessToken: accessToken));
    } on Exception catch (_) {
      emit(const SessionState.loggedOut());
    }
  }

  void unlockPasscode() {
    final current = state;
    if (current is SessionAuthenticated) {
      emit(current.copyWith(passcodeUnlocked: true));
    }
  }

  /// Re-reads the current user/profile from the API and re-emits the session.
  Future<void> refreshProfileNow() async {
    final current = state;
    if (current is SessionAuthenticated) {
      await _fetchAndEmitUser(accessToken: current.session.accessToken);
    }
  }

  /// Hydrates the session user, retrying transient failures.
  ///
  /// The profile (verification flags) and the passcode status are both load
  /// bearing for the onboarding gates, so a failure on either is retried rather
  /// than papered over with a default: guessing `isPasscodeSet == false` walks a
  /// fully-onboarded user into `/passcode-setup`, where `POST /passcode` answers
  /// 409 and the flow dead-ends.
  ///
  /// After [_maxHydrationAttempts] the session is treated as dead: the stored
  /// tokens are cleared and the user is sent back through the guest flow. The
  /// gates are derived from that profile, so guessing the flags would either
  /// hand a real user the shell with no passcode or walk an onboarded user back
  /// through setup — and a cold start would just retry the same dead tokens.
  Future<void> _fetchAndEmitUser({
    required String accessToken,
    AuthUserData? seed,
  }) async {
    for (var attempt = 1; attempt <= _maxHydrationAttempts; attempt++) {
      final user = await _hydrateUser(accessToken: accessToken, seed: seed);
      if (user == null) {
        if (attempt < _maxHydrationAttempts) {
          await Future<void>.delayed(_hydrationRetryDelay);
        }
        continue;
      }

      final currentSession = state;
      if (currentSession is SessionAuthenticated) {
        emit(
          SessionState.authenticated(
            session: currentSession.session,
            user: user,
            passcodeUnlocked: currentSession.passcodeUnlocked,
            isRestoredSession: currentSession.isRestoredSession,
          ),
        );
      }
      return;
    }

    // Only tear down a session that is still live — a logout or expiry that
    // landed mid-retry owns the state now.
    if (state is SessionAuthenticated) {
      await _endSession(const SessionState.loggedOut());
    }
  }

  /// One hydration attempt. Returns `null` when the data the onboarding gates
  /// depend on could not be read.
  Future<AuthUserData?> _hydrateUser({
    required String accessToken,
    AuthUserData? seed,
  }) async {
    try {
      Map<String, dynamic>? principal;
      try {
        final response = await _apiClient.get<dynamic>(Endpoints.authMe);
        final data = response.data;
        if (data is Map<String, dynamic>) principal = data;
      } on Exception {
        principal = null;
      }

      // `/profile` carries the verification flags the session needs to gate
      // onboarding; `/auth/me` supplies the role.
      Map<String, dynamic>? profile;
      try {
        final response = await _apiClient.get<dynamic>(Endpoints.profile);
        final data = response.data;
        if (data is Map<String, dynamic>) profile = data;
      } on Exception {
        profile = null;
      }
      // Required: every gate below reads a flag from it.
      if (profile == null) return null;

      final userMetadata = principal?['userMetadata'];
      final meta = userMetadata is Map<String, dynamic> ? userMetadata : null;

      bool biometricEnabled = seed?.isBiometricEnabled ?? false;
      if (getIt.isRegistered<BiometricService>()) {
        try {
          biometricEnabled = await getIt<BiometricService>()
              .isBiometricEnabled();
        } on Exception {
          biometricEnabled = false;
        }
      }

      // The backend owns passcode state, so it is read from `GET /passcode`.
      late final bool passcodeSet;
      if (getIt.isRegistered<PasscodeRepository>()) {
        try {
          passcodeSet = await getIt<PasscodeRepository>().hasPasscode();
        } on Exception {
          // Required: a wrong answer here either strands the user in the shell
          // with no passcode or dead-ends them on a 409 at `/passcode-setup`.
          return null;
        }
      } else {
        // No repository wired (unit tests). Fall back to the seed rather than
        // failing the whole hydration over an absent dependency.
        passcodeSet = seed?.isPasscodeSet ?? false;
      }

      return AuthUserData(
        id: profile['id'] as String? ?? seed?.id ?? '',
        email:
            (profile['email'] as String?) ??
            principal?['email'] as String? ??
            seed?.email ??
            '',
        fullName:
            (profile['fullName'] as String?) ??
            meta?['fullName'] as String? ??
            seed?.fullName,
        phone: (profile['phone'] as String?) ?? principal?['phone'] as String?,
        avatarUrl:
            (profile['avatarUrl'] as String?) ??
            meta?['avatarUrl'] as String? ??
            seed?.avatarUrl,
        isEmailVerified:
            profile['emailVerified'] as bool? ?? seed?.isEmailVerified ?? false,
        isPhoneVerified:
            profile['phoneVerified'] as bool? ?? seed?.isPhoneVerified ?? false,
        isBiometricEnabled: biometricEnabled,
        isPasscodeSet: passcodeSet,
        role: principal?['role'] as String? ?? seed?.role ?? 'USER',
      );
    } catch (_) {
      // A malformed payload throws rather than returning null; treat it the
      // same as a failed request so it is retried instead of leaving the
      // session permanently unhydrated.
      return null;
    }
  }
}

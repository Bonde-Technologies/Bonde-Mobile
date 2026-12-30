import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/config/app_globals.dart';
import '../../../core/config/app_lock_policy.dart';
import '../../../core/constants/endpoints.dart';
import '../../../core/di/di.dart';
import '../../../core/models/session_state.dart';
import '../../../core/network/api_client.dart';
import '../../../core/notifications/push_session_sync.dart';
import '../../../core/storage/token_storage.dart';
import '../../passcode/data/passcode_repository.dart';

/// Bootstraps and manages the global authentication session.
///
/// On startup: restores session from [TokenStorage] → emits
/// `authenticated` or `loggedOut`. Listens for token expiry events
/// pushed by the refresh interceptor.
class SessionCubit extends Cubit<SessionState> {
  SessionCubit({
    required this._tokenStorage,
    required this._apiClient,
    this.passcodeRepository,
  }) : super(const SessionState.unknown()) {
    _restoreSession();
  }

  final TokenStorage _tokenStorage;
  final ApiClient _apiClient;

  /// Resolves `GET /passcode` on the blocking boot path.
  ///
  /// Injected rather than pulled from the container on every call so the
  /// restore path can be driven from a test without standing up the whole DI
  /// graph. Falls back to the container, which is where it lives in the app.
  final PasscodeRepository? passcodeRepository;

  PasscodeRepository get _passcode =>
      passcodeRepository ??
      (getIt.isRegistered<PasscodeRepository>()
          ? getIt<PasscodeRepository>()
          : throw StateError('PasscodeRepository is not registered'));

  /// Profile hydration attempts before giving up and failing closed.
  static const int _maxHydrationAttempts = 3;

  /// Backoff between hydration attempts. An expired access token on a cold
  /// start is normal — the refresh interceptor renews it on the first request —
  /// so a transient 401 deserves a retry rather than a lockout screen.
  static const Duration _hydrationRetryDelay = Duration(milliseconds: 400);

  /// Wall-clock ceiling on the blocking part of the boot: reading tokens plus
  /// the passcode check.
  ///
  /// Keep startup bounded while allowing a cold API or token-refresh round
  /// trip to complete. The former eight-second deadline cleared valid sessions
  /// before a successful cold-start response arrived. Unconfirmed sessions
  /// still fail closed when this deadline expires.
  static const Duration _bootBudget = Duration(seconds: 15);

  // ---- commands from UI / interceptors ----

  /// Set once the boot reaches a terminal outcome. The budget can expire while
  /// an attempt is still in flight, and a late reply must not resurrect a
  /// session the watchdog has already torn down.
  bool _bootSettled = false;
  int _generation = 0;

  /// Invalidates an enrollment lease across logout/login, even for the same user.
  int _enrollmentLockRevision = 0;
  int get enrollmentRevision => _generation + _enrollmentLockRevision;

  @override
  void emit(SessionState state) {
    final previous = this.state;
    if (previous is SessionAuthenticated &&
        previous.passcodeUnlocked &&
        (state is! SessionAuthenticated || !state.passcodeUnlocked)) {
      _enrollmentLockRevision++;
    }
    super.emit(state);
  }

  /// Emits [state] unless the boot already settled while this awaited.
  ///
  /// Returns whether the emit happened, so callers can bail out of any further
  /// work once they have been overtaken.
  bool _emitUnlessBootSettled(SessionState next) {
    if (_bootSettled) return false;
    emit(next);
    return true;
  }

  Future<void> restoreSession() {
    _bootSettled = false;
    return _restoreSession();
  }

  /// Called after a successful login/register to persist + emit the session.
  Future<void> onAuthSuccess({
    required String accessToken,
    required String refreshToken,
    required DateTime expiry,
    AuthUserData? user,
  }) async {
    final generation = ++_generation;
    AppGlobals.pendingAutoLogin = null;
    await _tokenStorage.saveTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
      expiry: expiry,
    );
    if (isClosed || generation != _generation) return;
    _bootSettled = false;
    // A fresh sign-in has just proved identity, so it starts unlocked and is
    // never a restore.
    //
    // `passcodeSet` is left null on purpose. Signing in does not answer whether
    // this account has a passcode — a brand new one certainly does not, and an
    // existing one very likely does — and the auth response does not carry it.
    // Guessing either way would either skip setup for a new user or push a
    // returning user through setup for a passcode they already have.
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
    unawaited(_settleFreshLogin(accessToken: accessToken));
  }

  /// Resolves passcode status before hydrating this login's profile.
  Future<void> _settleFreshLogin({required String accessToken}) async {
    final generation = _generation;
    final passcodeSet = await _resolvePasscodeSet();
    if (isClosed || generation != _generation) return;
    if (passcodeSet == null) {
      await _failBoot();
      return;
    }
    final stored = await (
      _tokenStorage.readAccessToken(),
      _tokenStorage.readRefreshToken(),
      _tokenStorage.readExpiry(),
    ).wait;
    if (isClosed || generation != _generation) return;

    if (!_emitUnlessBootSettled(
      SessionState.authenticated(
        session: AuthSessionData(
          accessToken: stored.$1 ?? accessToken,
          refreshToken: stored.$2 ?? '',
          expiry: stored.$3 ?? DateTime.now().add(const Duration(minutes: 15)),
        ),
        passcodeSet: passcodeSet,
        passcodeUnlocked: true,
        isRestoredSession: false,
      ),
    )) {
      return;
    }

    _bootSettled = true;

    final user = await _hydrateProfile(accessToken: accessToken);
    if (user != null || isClosed || generation != _generation) return;

    // Signed in, but the profile is unreadable after every retry: there is
    // nothing in flight to release the router, so end the session rather than
    // strand the user on `/loading`.
    final current = state;
    if (current is SessionAuthenticated && current.user == null) {
      await _endSession(const SessionState.loggedOut());
    }
  }

  /// Clears storage and emits `loggedOut`.
  ///
  /// The server-side revoke is best-effort: the local session is torn down
  /// even when the call fails, because stranding the user in a half
  /// signed-out state is worse than a provider session lingering until it
  /// expires on its own.
  Future<void> logout() async {
    final generation = _generation;
    // Unregister while the account's bearer token is still available.
    if (getIt.isRegistered<PushSessionSync>()) {
      await getIt<PushSessionSync>().stop();
    }
    if (isClosed || generation != _generation) return;
    try {
      await _apiClient.post<dynamic>(Endpoints.authLogout);
    } on Exception {
      // Best-effort — always fall through to the local teardown.
    }
    if (!isClosed && generation == _generation) {
      await _endSession(const SessionState.loggedOut());
    }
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
    final generation = _generation;
    if (current is! SessionAuthenticated) return;

    // One keystore round trip. This runs on every 401, so the three serial
    // reads it used to make were latency on a path the user is already waiting
    // on while a request is retried.
    final stored = await (
      _tokenStorage.readAccessToken(),
      _tokenStorage.readRefreshToken(),
      _tokenStorage.readExpiry(),
    ).wait;

    final latest = state;
    if (isClosed ||
        generation != _generation ||
        latest is! SessionAuthenticated) {
      return;
    }
    final accessToken = stored.$1;
    final refreshToken = stored.$2;
    final expiry = stored.$3;
    if (accessToken == null || refreshToken == null || expiry == null) return;

    emit(
      SessionState.authenticated(
        session: AuthSessionData(
          accessToken: accessToken,
          refreshToken: refreshToken,
          expiry: expiry,
        ),
        // `passcodeSet` is load bearing for the unlock gate, and dropping it
        // here would reset it to null — which reads as "unknown" and would
        // strand a locked user on the loading screen mid-refresh.
        passcodeSet: latest.passcodeSet,
        user: latest.user,
        passcodeUnlocked: latest.passcodeUnlocked,
        isRestoredSession: latest.isRestoredSession,
      ),
    );
  }

  /// Shared teardown for logout and expiry.
  Future<void> _endSession(SessionState next) async {
    // Any in-flight boot or background read now describes a session that no
    // longer exists. Without this a reply that was already on the wire could
    // land afterwards and re-authenticate the cubit, which is how a user who
    // just logged out gets silently signed back in.
    _bootSettled = true;
    final generation = ++_generation;
    await _tokenStorage.clearAll();
    if (isClosed || generation != _generation) return;
    // pendingAutoLogin holds a plaintext password across the register →
    // verify-email → auto-login handoff. It must never outlive the session.
    AppGlobals.pendingAutoLogin = null;
    emit(next);
  }

  // ---- internals ----

  Future<void> _restoreSession() async {
    final generation = ++_generation;
    try {
      // One keystore round trip instead of three. These are independent reads
      // on the same encrypted store, so paying for them serially was pure boot
      // latency — and this is the very first thing the splash waits on.
      final stored = await (
        _tokenStorage.readAccessToken(),
        _tokenStorage.readRefreshToken(),
        _tokenStorage.readExpiry(),
      ).wait;

      if (isClosed || generation != _generation) return;
      final accessToken = stored.$1;
      final refreshToken = stored.$2;
      final expiry = stored.$3;

      if (accessToken == null || refreshToken == null || expiry == null) {
        // Stage 0 answered: no session, and nothing else needs to be fetched.
        // A signed-out cold start touches the network zero times.
        _bootSettled = true;
        emit(const SessionState.loggedOut());
        return;
      }

      final session = AuthSessionData(
        accessToken: accessToken,
        refreshToken: refreshToken,
        expiry: expiry,
      );

      // Emit with both hydration fields still `null` so the router can tell
      // "not answered yet" from "answered no" and park on the loading screen
      // rather than guessing a gate. This replace is not skipped for an expired
      // token: the refresh interceptor silently renews it on the first request,
      // and stage 1 rides along on that request.
      emit(
        SessionState.authenticated(
          session: session,
          isRestoredSession: true,
          passcodeUnlocked: sessionLockDisabledForTesting,
        ),
      );

      // Stage 1 is the only call on the boot's blocking path. It answers the
      // one question the next screen depends on: does this user get asked to
      // enter a passcode, or to create one? Everything else is deferred.
      final passcodeSet = await _resolvePasscodeSet();
      if (isClosed || generation != _generation) return;

      if (passcodeSet == null) {
        // Budget expired or the answer was unreadable. Fail closed: keeping
        // tokens we cannot even confirm a passcode for would strand the user
        // in a gate with no way past it.
        if (!isClosed && generation == _generation) await _failBoot();
        return;
      }

      if (!_emitUnlessBootSettled(
        SessionState.authenticated(
          session: session,
          passcodeSet: passcodeSet,
          isRestoredSession: true,
          passcodeUnlocked: sessionLockDisabledForTesting,
        ),
      )) {
        return;
      }

      _bootSettled = true;

      // Stage 2 runs off the critical path, while the user is still reading or
      // typing on the passcode screen. The verification gates are downstream of
      // the passcode regardless, so nothing is waiting on this yet.
      unawaited(
        _hydrateProfile(accessToken: accessToken).then((user) {
          if (user != null || isClosed || generation != _generation) return;
          // Stage 1 already answered, so the user is on the passcode screen and
          // the profile is the only thing standing between them and the rest of
          // onboarding. If it never lands there is nothing in flight to release
          // the router, so fail closed rather than park on `/loading` forever.
          final current = state;
          if (current is SessionAuthenticated && current.user == null) {
            unawaited(_endSession(const SessionState.loggedOut()));
          }
        }),
      );
    } on TimeoutException {
      if (!isClosed && generation == _generation) await _failBoot();
    } on Exception catch (_) {
      if (!isClosed && generation == _generation) await _failBoot();
    }
  }

  /// Tears the session down when the boot cannot complete.
  Future<void> _failBoot() async {
    if (_bootSettled) return;
    _bootSettled = true;
    await _endSession(const SessionState.loggedOut());
  }

  /// Reads whether a passcode exists, within the boot budget.
  ///
  /// Returns `null` when the budget expired or every attempt failed, which is
  /// distinct from `false` ("the server says there is no passcode") and `true`.
  Future<bool?> _resolvePasscodeSet() async {
    final stopwatch = Stopwatch()..start();

    Duration remaining() {
      final left = _bootBudget - stopwatch.elapsed;
      return left.isNegative ? Duration.zero : left;
    }

    for (var attempt = 1; attempt <= _maxHydrationAttempts; attempt++) {
      final budgetLeft = remaining();
      if (budgetLeft == Duration.zero) return null;

      try {
        return await _fetchPasscodeSet().timeout(budgetLeft);
      } on TimeoutException {
        return null;
      } on Exception {
        if (attempt < _maxHydrationAttempts) {
          // Never sleep past the budget, or the retry itself becomes the thing
          // that blows it.
          if (stopwatch.elapsed + _hydrationRetryDelay >= _bootBudget) {
            return null;
          }
          await Future<void>.delayed(_hydrationRetryDelay);
        }
      }
    }
    return null;
  }

  Future<bool> _fetchPasscodeSet() => _passcode.hasPasscode();

  /// Releases the passcode unlock gate.
  ///
  /// Also called after a successful passcode *setup*: the user has just typed
  /// the passcode they are being asked for, so asking them for it again on the
  /// next redirect would be absurd.
  void lockPasscodeForInactivity() {
    if (sessionLockDisabledForTesting) return;
    final current = state;
    if (current is SessionAuthenticated &&
        current.passcodeSet == true &&
        current.passcodeUnlocked) {
      emit(current.copyWith(passcodeUnlocked: false, isRestoredSession: true));
    }
  }

  void unlockPasscode() {
    final current = state;
    if (current is SessionAuthenticated) {
      emit(current.copyWith(passcodeUnlocked: true));
    }
  }

  /// A conflict proves a passcode exists, not that this setup entry matches it.
  /// Keep protected routes locked until the existing unlock flow verifies it.
  void requireExistingPasscodeUnlock() {
    final current = state;
    if (current is SessionAuthenticated) {
      emit(
        current.copyWith(
          passcodeSet: true,
          passcodeUnlocked: false,
          isRestoredSession: true,
        ),
      );
    }
  }

  /// Records whether a passcode exists, without a network round trip.
  ///
  /// Used after setup succeeds and on the 409 path, where the server has just
  /// told us the answer.
  void setPasscodeSet(bool value) {
    final current = state;
    if (current is SessionAuthenticated) {
      emit(current.copyWith(passcodeSet: value));
    }
  }

  /// Re-reads the profile from the API and re-emits the session.
  ///
  /// [failClosed] is for the screens that are about to leave the passcode
  /// flow, where the profile is the *next* thing they need and nothing else is
  /// in flight to retry it. Default hydration stays non-fatal: a background
  /// read that fails does not deserve to end a session the user just unlocked.
  /// Left that way, though, the router parks on `/loading` with no pending work
  /// left to release it — the one outcome the loading screen must never reach.
  Future<void> refreshProfileNow({bool failClosed = false}) async {
    final current = state;
    if (current is! SessionAuthenticated) return;

    final generation = _generation;
    final user = await _hydrateProfile(
      accessToken: current.session.accessToken,
    );
    if (isClosed || generation != _generation) return;
    if (!failClosed || user != null) return;

    // Nothing left in flight to release the router from `/loading`.
    final after = state;
    if (after is SessionAuthenticated) {
      await _endSession(const SessionState.loggedOut());
    }
  }

  /// Fetches the profile, retrying transient failures, and returns the user.
  ///
  /// This is stage 2: off the boot's critical path, and it only feeds the
  /// verification gates, which sit downstream of the passcode. It must not touch
  /// the passcode answer — that is stage 1's job, already decided by now, and
  /// re-deriving it here is how the old code coupled the two.
  ///
  /// Returning `null` rather than tearing the session down is deliberate. The
  /// user has already cleared the passcode gate at this point, so killing their
  /// session because a background profile read hiccupped would be a far worse
  /// outcome than briefly unverified navigation. Callers that are *about to
  /// need* the profile decide for themselves what an unanswered read means.
  Future<AuthUserData?> _hydrateProfile({required String accessToken}) async {
    final generation = _generation;
    for (var attempt = 1; attempt <= _maxHydrationAttempts; attempt++) {
      if (isClosed || generation != _generation) return null;
      final user = await _fetchProfile(accessToken: accessToken);
      if (isClosed || generation != _generation) return null;
      if (user == null) {
        if (attempt < _maxHydrationAttempts) {
          await Future<void>.delayed(_hydrationRetryDelay);
        }
        continue;
      }

      final currentSession = state;
      if (currentSession is! SessionAuthenticated) {
        // A logout or expiry landed while this was in flight and owns the
        // state now. The caller gets `null` so it does not treat a torn-down
        // session as a failed read and pile on.
        return null;
      }
      emit(
        SessionState.authenticated(
          session: currentSession.session,
          passcodeSet: currentSession.passcodeSet,
          user: user,
          passcodeUnlocked: currentSession.passcodeUnlocked,
          isRestoredSession: currentSession.isRestoredSession,
        ),
      );
      return user;
    }
    return null;
  }

  /// One profile attempt. Returns `null` when the payload could not be read.
  Future<AuthUserData?> _fetchProfile({required String accessToken}) async {
    try {
      final response = await _apiClient.get<dynamic>(Endpoints.profile);
      final data = response.data;
      if (data is! Map<String, dynamic>) return null;

      final id = data['id'];
      final email = data['email'];
      if (id is! String || id.isEmpty || email is! String || email.isEmpty) {
        return null;
      }
      return AuthUserData(
        id: id,
        email: email,
        isEmailVerified: data['emailVerified'] as bool? ?? false,
        isPhoneVerified: data['phoneVerified'] as bool? ?? false,
      );
    } catch (_) {
      // A malformed payload throws rather than returning null; treat it the
      // same as a failed request so it is retried instead of leaving the
      // session permanently unhydrated.
      return null;
    }
  }
}

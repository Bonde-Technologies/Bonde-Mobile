import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/endpoints.dart';
import '../../../core/models/session_state.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/token_storage.dart';

/// Bootstraps and manages the global authentication session.
///
/// On startup: restores session from [TokenStorage] → emits
/// `authenticated` or `loggedOut`. Listens for token expiry events
/// pushed by the refresh interceptor.
class SessionCubit extends Cubit<SessionState> {
  SessionCubit({
    required this._tokenStorage,
    required this._apiClient,
  }) : super(const SessionState.unknown()) {
    _restoreSession();
  }

  final TokenStorage _tokenStorage;
  final ApiClient _apiClient;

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
    await _fetchAndEmitUser(accessToken: accessToken, seed: user);
  }

  /// Clears storage and emits `loggedOut`.
  Future<void> logout() async {
    await _tokenStorage.clearAll();
    emit(const SessionState.loggedOut());
  }

  /// Invoked by the refresh interceptor when refresh fails.
  Future<void> onSessionExpired() async {
    await _tokenStorage.clearAll();
    emit(const SessionState.sessionExpired());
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

      if (session.isExpired) {
        // Let the refresh interceptor handle silent refresh on next request.
        emit(SessionState.authenticated(session: session));
      } else {
        emit(SessionState.authenticated(session: session));
        unawaited(_fetchAndEmitUser(accessToken: accessToken));
      }
    } on Exception catch (_) {
      emit(const SessionState.loggedOut());
    }
  }

  Future<void> _fetchAndEmitUser({
    required String accessToken,
    AuthUserData? seed,
  }) async {
    try {
      final response = await _apiClient.get<dynamic>(Endpoints.authMe);
      final data = response.data;
      // `/auth/me` returns AuthPrincipalDto: { userId, email, phone, role, ... }.
      if (data is Map<String, dynamic>) {
        final userMetadata = data['userMetadata'];
        final principal = AuthUserData(
          id: (data['userId'] ?? data['id'] ?? '') as String,
          email: (data['email'] ?? '') as String,
          phone: data['phone'] as String?,
          fullName: (userMetadata is Map<String, dynamic>
              ? userMetadata['fullName'] as String?
              : null) ??
              seed?.fullName,
          avatarUrl: (userMetadata is Map<String, dynamic>
              ? userMetadata['avatarUrl'] as String?
              : null) ??
              seed?.avatarUrl,
          role: (data['role'] as String?) ?? seed?.role ?? 'USER',
        );
        final currentSession = state;
        if (currentSession is SessionAuthenticated) {
          emit(SessionState.authenticated(
            session: currentSession.session,
            user: principal,
          ));
        }
      }
    } on Exception catch (_) {
      // Non-critical — session stays valid without user details.
    }
  }
}
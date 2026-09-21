// ignore_for_file: comment_references
import 'package:freezed_annotation/freezed_annotation.dart';

part 'auth_session.freezed.dart';
part 'auth_session.g.dart';

/// Lightweight session state held by [SessionCubit].
///
/// Tokens are persisted in [TokenStorage]; this model is the in-memory
/// representation only (never serialised to disk).
@freezed
sealed class AuthSession with _$AuthSession {
  const factory AuthSession({
    required String accessToken,
    required String refreshToken,
    required DateTime expiry,
    required String userId,
    String? email,
  }) = _AuthSession;

  factory AuthSession.fromJson(Map<String, dynamic> json) =>
      _$AuthSessionFromJson(json);
}

extension AuthSessionX on AuthSession {
  bool get isExpired => DateTime.now().isAfter(expiry);
}

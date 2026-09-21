import 'package:freezed_annotation/freezed_annotation.dart';

part 'user.freezed.dart';
part 'user.g.dart';

/// Core user entity returned by `/api/auth/me` and login/register flows.
@freezed
sealed class User with _$User {
  const factory User({
    required String id,
    required String email,
    String? fullName,
    String? phone,
    String? avatarUrl,
    required bool isEmailVerified,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) = _User;

  factory User.fromJson(Map<String, dynamic> json) => _$UserFromJson(json);
}

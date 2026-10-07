import 'package:freezed_annotation/freezed_annotation.dart';

part 'kyc_status.freezed.dart';
part 'kyc_status.g.dart';

/// Identity-verification state from `GET /api/kyc` and `POST /api/kyc/verify`.
///
/// The backend verifies the **BVN** only; the NIN is collected and stored but
/// not checked, so [ninVerified] stays false while [identityVerified] tracks
/// the BVN outcome. Raw identifiers are never returned.
@freezed
sealed class KycStatus with _$KycStatus {
  const KycStatus._();

  const factory KycStatus({
    required String status,
    @Default(false) bool bvnVerified,
    @Default(false) bool ninVerified,
    @Default(false) bool identityVerified,
    DateTime? bvnVerifiedAt,
    DateTime? ninVerifiedAt,
  }) = _KycStatus;

  factory KycStatus.fromJson(Map<String, dynamic> json) =>
      _$KycStatusFromJson(json);

  static const KycStatus empty = KycStatus(status: 'PENDING');
}

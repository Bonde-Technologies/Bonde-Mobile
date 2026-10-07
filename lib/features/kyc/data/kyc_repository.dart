import 'package:injectable/injectable.dart';

import '../../../core/constants/endpoints.dart';
import '../../../core/network/api_client.dart';
import 'kyc_status.dart';

/// Identity-verification access.
///
/// Reads/writes are scoped to the authenticated user by the server; the auth +
/// refresh interceptors attach the bearer token already. The BVN is checked
/// server-side and the NIN is stored (hashed) but not verified.
@LazySingleton()
class KycRepository {
  KycRepository(this._api);

  final ApiClient _api;

  Future<KycStatus> status() async {
    final response = await _api.get<Map<String, dynamic>>(Endpoints.kyc);
    return KycStatus.fromJson(response.data!);
  }

  Future<KycStatus> verify({required String bvn, required String nin}) async {
    final response = await _api.post<Map<String, dynamic>>(
      Endpoints.kycVerify,
      data: <String, dynamic>{'bvn': bvn, 'nin': nin},
    );
    return KycStatus.fromJson(response.data!);
  }
}

import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';

import '../../../core/constants/endpoints.dart';
import '../../../core/errors/api_failure.dart';
import '../../../core/network/api_client.dart';

/// Backend passcode (transaction PIN) surface.
///
/// All calls are scoped to the authenticated user by the server; the auth +
/// refresh interceptors already attach the bearer token. Sensitive routes are
/// strictly throttled server-side and carry a failed-attempt lockout. The
/// hash never leaves the backend — only the 4-digit value is sent.
@LazySingleton()
class PasscodeRepository {
  PasscodeRepository(this._api);

  final ApiClient _api;

  /// Whether the user has a passcode set (`GET /passcode`).
  Future<bool> hasPasscode() async {
    final response = await _api.get<Map<String, dynamic>>(Endpoints.passcode);
    final exists = response.data?['hasPasscode'];
    if (exists is! bool) {
      throw const ApiFailure(
        kind: FailureKind.server,
        message: 'Could not confirm passcode status. Please try again.',
      );
    }
    return exists;
  }

  /// One-time setup (`POST /passcode`). 409 when already set.
  Future<void> create(String passcode, {CancelToken? cancelToken}) =>
      _api.post<void>(
        Endpoints.passcode,
        data: <String, dynamic>{'passcode': passcode},
        cancelToken: cancelToken,
        showProcessing: false,
      );

  /// Change the passcode (`PATCH /passcode`); requires the current one.
  Future<void> update({
    required String currentPasscode,
    required String newPasscode,
    CancelToken? cancelToken,
  }) => _api.patch<void>(
    Endpoints.passcode,
    cancelToken: cancelToken,
    data: <String, dynamic>{
      'currentPasscode': currentPasscode,
      'newPasscode': newPasscode,
    },
  );

  /// Re-verify a passcode before a sensitive action (`POST /passcode/validate`);
  /// 401 + lockout on repeated failures.
  Future<void> validate(String passcode, {CancelToken? cancelToken}) async {
    final response = await _api.post<Map<String, dynamic>>(
      Endpoints.passcodeValidate,
      data: <String, dynamic>{'passcode': passcode},
      cancelToken: cancelToken,
      showProcessing: false,
    );
    if (response.data?['valid'] != true) {
      throw const ApiFailure(
        kind: FailureKind.server,
        message: 'Could not confirm passcode verification.',
      );
    }
  }
}

import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/network/api_client.dart';
import '../../../core/services/app_processing.dart';
import 'delivery_address.dart';
import 'profile_request_scope.dart';

/// Owner-scoped profile APIs. Payment amounts and entitlements come from the server.
class ProfileRepository {
  ProfileRepository(this.api, {Dio? uploadClient, this.scope})
    : _uploadClient =
          uploadClient ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 30),
              sendTimeout: const Duration(seconds: 30),
              receiveTimeout: const Duration(seconds: 30),
            ),
          );
  final ApiClient api;
  final ProfileRequestScope? scope;
  void checkOwner() {
    scope?.check();
    ProfileRequestScope.current?.check();
  }

  Future<T> _request<T>(Future<T> Function() request) async {
    checkOwner();
    final value = await request();
    checkOwner();
    return value;
  }

  final Dio _uploadClient;
  Future<Map<String, dynamic>> get(String path) async {
    final record = Map<String, dynamic>.from(
      (await _request(() => api.get<dynamic>(path))).data
          as Map<String, dynamic>,
    );
    if (path == '/profile' &&
        scope?.account != null &&
        record['id'] != scope!.account) {
      throw const ProfileRequestRetired();
    }
    return record;
  }

  Future<List<Map<String, dynamic>>> list(String path) async =>
      ((await _request(() => api.get<dynamic>(path))).data as List)
          .map((e) => Map<String, dynamic>.from(e as Map<String, dynamic>))
          .toList();
  Future<Map<String, dynamic>> post(
    String path, [
    Map<String, dynamic>? data,
  ]) async => Map<String, dynamic>.from(
    (await _request(() => api.post<dynamic>(path, data: data))).data
        as Map<String, dynamic>,
  );
  Future<void> delete(String path) async {
    await _request(() => api.delete<dynamic>(path));
  }

  Future<void> patch(String path, Map<String, dynamic> data) async {
    await _request(() => api.patch<dynamic>(path, data: data));
  }

  Future<Map<String, dynamic>> updatePreferences(Map<String, dynamic> data) async =>
      Map<String, dynamic>.from((await _request(() => api.patch<dynamic>('/profile/preferences', data: data))).data as Map);

  Future<List<DeliveryAddress>> addresses() async =>
      ((await _request(() => api.get<dynamic>('/profile/addresses'))).data
              as List)
          .map(
            (e) =>
                DeliveryAddress.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList();

  Future<DeliveryAddress> createAddress(
    DeliveryAddress address, {
    bool setAsDefault = false,
  }) async {
    final data = (await _request(
      () => api.post<dynamic>(
        '/profile/addresses',
        data: {...address.toJson(), 'setAsDefault': setAsDefault},
        showProcessing: false,
      ),
    )).data;
    return DeliveryAddress.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<DeliveryAddress> updateAddress(DeliveryAddress address) async {
    final data = (await _request(
      () => api.patch<dynamic>(
        '/profile/addresses/${address.id}',
        data: address.toJson(),
        showProcessing: false,
      ),
    )).data;
    return DeliveryAddress.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<void> deleteAddress(String id) =>
      _request(() => api.delete<dynamic>('/profile/addresses/$id'));

  Future<DeliveryAddress> setDefaultAddress(String id) async {
    final data = (await _request(
      () => api.post<dynamic>('/profile/addresses/$id/default'),
    )).data;
    return DeliveryAddress.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<AvatarDraft> prepareAvatar(String userId, XFile file) async {
    checkOwner();
    final account = scope?.account ?? ProfileRequestScope.current?.account;
    if (account != null && account != userId) {
      throw const ProfileRequestRetired();
    }
    final bytes = await file.readAsBytes();
    checkOwner();
    if (bytes.isEmpty || bytes.length > 5 * 1024 * 1024) {
      throw const FormatException('Choose a photo smaller than 5 MB.');
    }
    final ext = file.name.split('.').last.toLowerCase();
    final type = switch (ext) {
      'png' => 'image/png',
      'jpg' || 'jpeg' => 'image/jpeg',
      'webp' => 'image/webp',
      _ => throw const FormatException('Choose a PNG, JPEG or WebP photo.'),
    };
    return AvatarDraft(
      userId,
      'u-$userId/avatar-${DateTime.now().microsecondsSinceEpoch}.$ext',
      Uint8List.fromList(bytes),
      type,
    );
  }

  Future<void> saveAvatar(
    AvatarDraft draft, {
    CancelToken? cancelToken,
    void Function(String)? onStage,
  }) async {
    checkOwner();
    final account = scope?.account ?? ProfileRequestScope.current?.account;
    if (account != null && account != draft.userId) {
      throw const ProfileRequestRetired();
    }
    if (draft.confirmed) return;
    if (draft.linkUncertain) throw const AvatarLinkUnconfirmed();
    if (!draft.uploaded) {
      onStage?.call('Preparing upload');
      final signed = Map<String, dynamic>.from(
        (await _request(
              () => api.post<dynamic>(
                '/storage/upload-url',
                data: {
                  'bucket': 'bonde-avatars',
                  'path': draft.path,
                  'contentType': draft.type,
                  'size': draft.bytes.length,
                },
                cancelToken: cancelToken,
                showProcessing: false,
              ),
            )).data
            as Map,
      );
      final url = Uri.tryParse('${signed['uploadUrl']}');
      if (url == null ||
          !url.hasAuthority ||
          !const ['https', 'http'].contains(url.scheme) ||
          url.userInfo.isNotEmpty) {
        throw const FormatException('Photo upload is unavailable. Try again.');
      }
      checkOwner();
      onStage?.call('Uploading photo');
      try {
        await _uploadClient.put<dynamic>(
          url.toString(),
          data: Stream.value(draft.bytes),
          cancelToken: cancelToken,
          options: Options(
            headers: {
              'Content-Type': draft.type,
              'Content-Length': draft.bytes.length,
            },
          ),
        );
      } catch (_) {
        draft.path =
            'u-${draft.userId}/avatar-${DateTime.now().microsecondsSinceEpoch}.${draft.type == 'image/png'
                ? 'png'
                : draft.type == 'image/webp'
                ? 'webp'
                : 'jpg'}';
        rethrow;
      }
      checkOwner();
      draft.uploaded = true;
    }
    onStage?.call('Saving photo');
    checkOwner();
    draft.linkUncertain = true;
    try {
      await _request(
        () => api.patch<dynamic>(
          '/profile/avatar',
          data: {'path': draft.path},
          cancelToken: cancelToken,
          showProcessing: false,
        ),
      );
    } on ProfileRequestRetired {
      rethrow;
    } catch (_) {
      throw const AvatarLinkUnconfirmed();
    }
    draft.confirmed = true;
    draft.linkUncertain = false;
  }

  Future<bool> checkAvatar(AvatarDraft draft) async {
    checkOwner();
    final account = scope?.account ?? ProfileRequestScope.current?.account;
    if (account != null && account != draft.userId) {
      throw const ProfileRequestRetired();
    }
    final record = await get('/profile');
    checkOwner();
    final confirmed = draft.matches(record['avatarUrl']);
    draft.confirmed = confirmed;
    draft.linkUncertain = false;
    return confirmed;
  }

  Future<void> avatar(String userId, XFile file) => AppProcessing.instance.run(
    () async {
      checkOwner();
      final expected = scope?.account ?? ProfileRequestScope.current?.account;
      if (expected != null && userId != expected) {
        throw const ProfileRequestRetired();
      }
      final bytes = await file.readAsBytes();
      checkOwner();
      if (bytes.length > 5 * 1024 * 1024) {
        throw const FormatException('Choose an image smaller than 5 MB.');
      }
      final ext = file.name.split('.').last.toLowerCase();
      final type = switch (ext) {
        'png' => 'image/png',
        'jpg' || 'jpeg' => 'image/jpeg',
        'webp' => 'image/webp',
        _ => throw const FormatException('Choose a PNG, JPEG or WebP image.'),
      };
      final path =
          'u-$userId/avatar-${DateTime.now().microsecondsSinceEpoch}.$ext';
      final signed = await post('/storage/upload-url', {
        'bucket': 'bonde-avatars',
        'path': path,
        'contentType': type,
        'size': bytes.length,
      });
      // A separate client prevents sending the account bearer token to storage.
      checkOwner();
      await _uploadClient.put<dynamic>(
        signed['uploadUrl'] as String,
        data: Stream.value(bytes),
        options: Options(
          headers: {'Content-Type': type, 'Content-Length': bytes.length},
        ),
      );
      checkOwner();
      await patch('/profile/avatar', {'path': path});
    },
  );
}

/// Retained only in the editor; an acknowledged upload is not repeated on link retry.
class AvatarDraft {
  AvatarDraft(this.userId, this.path, this.bytes, this.type);
  final String userId, type;
  String path;
  final Uint8List bytes;
  bool uploaded = false, linkUncertain = false, confirmed = false;
  bool matches(Object? url) {
    if (url is! String) return false;
    try {
      return Uri.decodeComponent(
        Uri.parse(url).path,
      ).endsWith('/bonde-avatars/$path');
    } catch (_) {
      return false;
    }
  }
}

class AvatarLinkUnconfirmed implements Exception {
  const AvatarLinkUnconfirmed();
}

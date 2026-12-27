import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/services/app_processing.dart';
import 'delivery_address.dart';

/// Owner-scoped profile APIs. Payment amounts and entitlements come from the server.
class ProfileRepository {
  ProfileRepository(this.api, {Dio? uploadClient})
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
  final Dio _uploadClient;
  Future<Map<String, dynamic>> get(String path) async =>
      Map<String, dynamic>.from(
        (await api.get<dynamic>(path)).data as Map<String, dynamic>,
      );
  Future<List<Map<String, dynamic>>> list(String path) async =>
      ((await api.get<dynamic>(path)).data as List)
          .map((e) => Map<String, dynamic>.from(e as Map<String, dynamic>))
          .toList();
  Future<Map<String, dynamic>> post(
    String path, [
    Map<String, dynamic>? data,
  ]) async => Map<String, dynamic>.from(
    (await api.post<dynamic>(path, data: data)).data as Map<String, dynamic>,
  );
  Future<void> patch(String path, Map<String, dynamic> data) async {
    await api.patch<dynamic>(path, data: data);
  }

  Future<List<DeliveryAddress>> addresses() async =>
      ((await api.get<dynamic>('/profile/addresses')).data as List)
          .map(
            (e) =>
                DeliveryAddress.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList();

  Future<DeliveryAddress> createAddress(
    DeliveryAddress address, {
    bool setAsDefault = false,
  }) async {
    final data = (await api.post<dynamic>(
      '/profile/addresses',
      data: {...address.toJson(), 'setAsDefault': setAsDefault},
      showProcessing: false,
    )).data;
    return DeliveryAddress.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<DeliveryAddress> updateAddress(DeliveryAddress address) async {
    final data = (await api.patch<dynamic>(
      '/profile/addresses/${address.id}',
      data: address.toJson(),
      showProcessing: false,
    )).data;
    return DeliveryAddress.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<void> deleteAddress(String id) =>
      api.delete<dynamic>('/profile/addresses/$id');

  Future<DeliveryAddress> setDefaultAddress(String id) async {
    final data = (await api.post<dynamic>(
      '/profile/addresses/$id/default',
    )).data;
    return DeliveryAddress.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<void> avatar(String userId, XFile file) => AppProcessing.instance.run(
    () async {
      final bytes = await file.readAsBytes();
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
      await _uploadClient.put<dynamic>(
        signed['uploadUrl'] as String,
        data: Stream.value(bytes),
        options: Options(
          headers: {'Content-Type': type, 'Content-Length': bytes.length},
        ),
      );
      await patch('/profile/avatar', {'path': path});
    },
  );
}

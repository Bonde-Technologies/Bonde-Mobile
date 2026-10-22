import 'dart:typed_data';

import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/features/profile/data/profile_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';
import '../../helpers/mock_adapter.dart';

class _Api extends Mock implements ApiClient {}

void main() {
  test(
    'avatar uploads to storage separately before saving the owner path',
    () async {
      final api = _Api();
      final adapter = MockAdapter((_) => jsonResponse({}));
      final upload = Dio()..httpClientAdapter = adapter;
      addTearDown(() => upload.close(force: true));
      when(
        () =>
            api.post<dynamic>('/storage/upload-url', data: any(named: 'data')),
      ).thenAnswer(
        (_) async => Response<dynamic>(
          requestOptions: RequestOptions(),
          data: {'uploadUrl': 'https://storage.example.com/avatar'},
        ),
      );
      when(
        () => api.patch<dynamic>('/profile/avatar', data: any(named: 'data')),
      ).thenAnswer(
        (_) async => Response<dynamic>(
          requestOptions: RequestOptions(),
          data: <String, dynamic>{},
        ),
      );
      await ProfileRepository(api, uploadClient: upload).avatar(
        'owner',
        XFile.fromData(
          Uint8List.fromList([1, 2, 3]),
          path: '/tmp/photo.png',
          name: 'photo.png',
          mimeType: 'image/png',
        ),
      );
      expect(adapter.requests.single.method, 'PUT');
      expect(adapter.requests.single.headers, isNot(contains('Authorization')));
      final saved =
          verify(
                () => api.patch<dynamic>(
                  '/profile/avatar',
                  data: captureAny(named: 'data'),
                ),
              ).captured.single
              as Map;
      expect(saved['path'], startsWith('u-owner/avatar-'));
    },
  );
  test('unsupported images never request a signed upload', () async {
    final api = _Api();
    await expectLater(
      ProfileRepository(api).avatar(
        'owner',
        XFile.fromData(Uint8List.fromList([1]), name: 'photo.gif'),
      ),
      throwsA(isA<FormatException>()),
    );
    verifyNever(() => api.post<dynamic>(any(), data: any(named: 'data')));
  });
}

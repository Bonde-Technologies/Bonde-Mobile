import 'dart:typed_data';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/features/profile/data/profile_repository.dart';
import 'package:bonde/features/profile/data/profile_request_scope.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import '../../helpers/avatar_fixture.dart';
import '../../helpers/mock_adapter.dart';

class Api extends Mock implements ApiClient {}

Response<dynamic> response(Object? value) =>
    Response(requestOptions: RequestOptions(), data: value);
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Api api;
  late MockAdapter adapter;
  late Dio client;
  late ProfileRepository repo;
  late AvatarDraft draft;
  late bool active;
  setUp(() async {
    api = Api();
    adapter = MockAdapter((_) => jsonResponse({}));
    client = Dio()..httpClientAdapter = adapter;
    active = true;
    repo = ProfileRepository(
      api,
      uploadClient: client,
      scope: ProfileRequestScope(() => active, account: 'owner'),
    );
    draft = await repo.prepareAvatar('owner', await avatarFixture());
    when(
      () => api.post<dynamic>(
        '/storage/upload-url',
        data: any(named: 'data'),
        cancelToken: any(named: 'cancelToken'),
        showProcessing: false,
      ),
    ).thenAnswer(
      (_) async =>
          response({'uploadUrl': 'https://storage.example.test/upload'}),
    );
    when(
      () => api.patch<dynamic>(
        '/profile/avatar',
        data: any(named: 'data'),
        cancelToken: any(named: 'cancelToken'),
        showProcessing: false,
      ),
    ).thenAnswer((_) async => response({}));
  });
  tearDown(() => client.close(force: true));
  test(
    'upload uses separate transport without account bearer before linking',
    () async {
      await repo.saveAvatar(draft);
      expect(adapter.requests.single.method, 'PUT');
      expect(adapter.requests.single.headers, isNot(contains('Authorization')));
      expect(draft.confirmed, isTrue);
      expect(draft.uploaded, isTrue);
      verify(
        () => api.patch<dynamic>(
          '/profile/avatar',
          data: {'path': draft.path},
          cancelToken: null,
          showProcessing: false,
        ),
      ).called(1);
    },
  );
  test(
    'uncertain linking checks current identity and does not upload again',
    () async {
      when(
        () => api.patch<dynamic>(
          '/profile/avatar',
          data: any(named: 'data'),
          cancelToken: any(named: 'cancelToken'),
          showProcessing: false,
        ),
      ).thenThrow(StateError('response lost'));
      await expectLater(
        repo.saveAvatar(draft),
        throwsA(isA<AvatarLinkUnconfirmed>()),
      );
      expect(draft.linkUncertain, isTrue);
      when(() => api.get<dynamic>('/profile')).thenAnswer(
        (_) async => response({
          'id': 'owner',
          'avatarUrl':
              'https://storage.example.test/object/public/bonde-avatars/${draft.path}',
        }),
      );
      expect(await repo.checkAvatar(draft), isTrue);
      await repo.saveAvatar(draft);
      expect(adapter.requests.length, 1);
      verify(
        () => api.patch<dynamic>(
          '/profile/avatar',
          data: any(named: 'data'),
          cancelToken: any(named: 'cancelToken'),
          showProcessing: false,
        ),
      ).called(1);
    },
  );
  test(
    'read mismatch permits an explicit link retry using acknowledged upload',
    () async {
      var attempts = 0;
      when(
        () => api.patch<dynamic>(
          '/profile/avatar',
          data: any(named: 'data'),
          cancelToken: any(named: 'cancelToken'),
          showProcessing: false,
        ),
      ).thenAnswer((_) async {
        if (attempts++ == 0) throw StateError('unconfirmed');
        return response({});
      });
      await expectLater(
        repo.saveAvatar(draft),
        throwsA(isA<AvatarLinkUnconfirmed>()),
      );
      when(
        () => api.get<dynamic>('/profile'),
      ).thenAnswer((_) async => response({'id': 'owner', 'avatarUrl': null}));
      expect(await repo.checkAvatar(draft), isFalse);
      await repo.saveAvatar(draft);
      expect(attempts, 2);
      expect(adapter.requests.length, 1);
    },
  );
  test(
    'failed status read cannot release an uncertain link for blind retry',
    () async {
      draft.uploaded = true;
      draft.linkUncertain = true;
      when(() => api.get<dynamic>('/profile')).thenThrow(StateError('offline'));
      await expectLater(repo.checkAvatar(draft), throwsStateError);
      expect(draft.linkUncertain, isTrue);
      await expectLater(
        repo.saveAvatar(draft),
        throwsA(isA<AvatarLinkUnconfirmed>()),
      );
      expect(adapter.requests, isEmpty);
    },
  );
  test('retired or wrong account cannot sign or link a draft', () async {
    active = false;
    await expectLater(
      repo.saveAvatar(draft),
      throwsA(isA<ProfileRequestRetired>()),
    );
    active = true;
    final other = AvatarDraft(
      'other',
      'u-other/avatar.png',
      Uint8List.fromList([1]),
      'image/png',
    );
    await expectLater(
      repo.saveAvatar(other),
      throwsA(isA<ProfileRequestRetired>()),
    );
    expect(adapter.requests, isEmpty);
    verifyNever(
      () => api.post<dynamic>(
        any(),
        data: any(named: 'data'),
        cancelToken: any(named: 'cancelToken'),
        showProcessing: false,
      ),
    );
  });
  test('malformed signed URL never sends the selected bytes', () async {
    when(
      () => api.post<dynamic>(
        '/storage/upload-url',
        data: any(named: 'data'),
        cancelToken: any(named: 'cancelToken'),
        showProcessing: false,
      ),
    ).thenAnswer((_) async => response({'uploadUrl': 'not-a-url'}));
    await expectLater(repo.saveAvatar(draft), throwsA(isA<FormatException>()));
    expect(adapter.requests, isEmpty);
  });
}

import 'dart:async';

import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/services/profile_preferences.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/profile/data/avatar_image.dart';
import 'package:bonde/features/profile/data/profile_repository.dart';
import 'package:bonde/features/profile/presentation/avatar_editor.dart';
import 'package:bonde/features/profile/presentation/profile_avatar.dart';
import 'package:bonde/features/profile/presentation/profile_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/avatar_fixture.dart';
import '../../helpers/passcode_entry_fakes.dart';
import '../../helpers/set_design_size.dart';

class AvatarApi extends Mock implements ApiClient {}

class AvatarTestRepo extends ProfileRepository {
  AvatarTestRepo(super.api, this.profile);
  final Map<String, dynamic> profile;
  int prepares = 0, saves = 0, checks = 0, reads = 0;
  Object? saveError, readError;
  Completer<void>? gate;
  AvatarDraft? draft;
  @override
  Future<AvatarDraft> prepareAvatar(String userId, XFile file) async {
    checkOwner();
    prepares++;
    return draft = AvatarDraft(
      userId,
      'u-$userId/avatar-fixture.png',
      await file.readAsBytes(),
      'image/png',
    );
  }

  @override
  Future<void> saveAvatar(
    AvatarDraft value, {
    CancelToken? cancelToken,
    void Function(String)? onStage,
  }) async {
    checkOwner();
    saves++;
    onStage?.call('Uploading photo');
    if (gate != null) {
      await Future.any([
        gate!.future,
        if (cancelToken != null)
          cancelToken.whenCancel.then<void>((e) => throw e),
      ]);
    }
    checkOwner();
    if (saveError != null) {
      if (saveError is AvatarLinkUnconfirmed) {
        value.uploaded = true;
        value.linkUncertain = true;
      }
      throw saveError!;
    }
    value.confirmed = true;
    value.uploaded = true;
    value.linkUncertain = false;
    profile['avatarUrl'] =
        'https://fixture.example/storage/bonde-avatars/${value.path}';
  }

  @override
  Future<Map<String, dynamic>> get(String path) async {
    checkOwner();
    reads++;
    if (readError != null) throw readError!;
    return Map.from(profile);
  }

  @override
  Future<bool> checkAvatar(AvatarDraft value) async {
    checkOwner();
    checks++;
    final data = await get('/profile');
    final match = value.matches(data['avatarUrl']);
    value.confirmed = match;
    value.linkUncertain = false;
    return match;
  }
}

Response<dynamic> avatarResponse(Object? data) => Response<dynamic>(
  requestOptions: RequestOptions(path: 'synthetic'),
  data: data,
);
void main() {
  late AvatarApi api;
  late AvatarTestRepo repo;
  late EntrySession session;
  late Map<String, dynamic> profile;
  late XFile photo;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await ProfilePreferences.instance.bind(null);
    await ProfilePreferences.instance.bind('owner');
    session = EntrySession(unlocked: true, id: 'owner');
    api = AvatarApi();
    getIt.registerSingleton<ApiClient>(api);
    profile = {
      'id': 'owner',
      'fullName': 'Example Owner',
      'username': 'example',
      'email': 'owner@example.test',
      'phone': '+2348000000000',
      'phoneVerified': true,
      'identityVerified': true,
    };
    repo = AvatarTestRepo(api, profile);
    photo = await avatarFixture();
    when(() => api.get<dynamic>(any())).thenAnswer(
      (i) async => avatarResponse(
        i.positionalArguments.first == '/profile' ? profile : {},
      ),
    );
  });
  tearDown(() async {
    await session.close();
    await getIt.reset();
    await ProfilePreferences.instance.bind(null);
  });
  Future<void> mount(WidgetTester t, {AvatarPicker? picker}) async {
    setDesignSize(t);
    await t.pumpWidget(
      MaterialApp(
        theme: BondeTheme.dark(),
        builder: (_, child) => BlocProvider<SessionCubit>.value(
          value: session.cubit,
          child: child!,
        ),
        home: ProfileScreen(
          edit: true,
          avatarPicker: picker ?? () => Future.value(photo),
          avatarRepository: repo,
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('change-profile-photo')));
    await t.pumpAndSettle();
  }

  Future<void> tap(WidgetTester t, String label) async {
    final f = find.widgetWithText(BondeButton, label);
    await t.scrollUntilVisible(
      f,
      180,
      scrollable: find.byType(Scrollable).last,
    );
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await flushAvatar(t);
  }

  testWidgets('selection is reviewed and never uploaded before explicit Save', (
    t,
  ) async {
    await mount(t);
    await tap(t, 'Choose from photos');
    expect(find.byKey(const ValueKey('avatar-preview')), findsOneWidget);
    expect(repo.saves, 0);
    await tap(t, 'Save photo');
    expect(repo.saves, 1);
    expect(find.text('Photo saved'), findsOneWidget);
    await primeAvatar(t, profile['avatarUrl'] as String, repo.draft!.bytes);
    await tap(t, 'Back to Profile');
    expect(find.byType(AvatarEditor), findsNothing);
    verify(() => api.get<dynamic>('/profile')).called(2);
  });
  testWidgets('native picker cancellation does not mutate Profile', (t) async {
    await mount(t, picker: () async => null);
    await tap(t, 'Choose from photos');
    expect(find.byKey(const ValueKey('avatar-preview')), findsNothing);
    expect(repo.prepares, 0);
    await tap(t, 'Cancel');
    expect(find.byType(AvatarEditor), findsNothing);
  });
  testWidgets(
    'expected native pause and resume retains only the opening session',
    (t) async {
      final picker = Completer<XFile?>();
      await mount(t, picker: () => picker.future);
      await t.tap(find.widgetWithText(BondeButton, 'Choose from photos'));
      await t.pump();
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      picker.complete(photo);
      await flushAvatar(t);
      expect(find.byKey(const ValueKey('avatar-preview')), findsOneWidget);
      expect(repo.saves, 0);
    },
  );
  testWidgets('late native selection cannot adopt another account', (t) async {
    final picker = Completer<XFile?>();
    await mount(t, picker: () => picker.future);
    await t.tap(find.widgetWithText(BondeButton, 'Choose from photos'));
    await t.pump();
    session.replace(id: 'other');
    picker.complete(photo);
    await flushAvatar(t);
    expect(find.byKey(const ValueKey('avatar-preview')), findsNothing);
    expect(repo.prepares, 0);
  });
  testWidgets('same-account revision clears a reviewed photo', (t) async {
    await mount(t);
    await tap(t, 'Choose from photos');
    session.revision++;
    session.events.add(session.state);
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('avatar-preview')), findsNothing);
    expect(find.text('Save photo'), findsNothing);
  });
  testWidgets('background outside selection discards the local draft', (
    t,
  ) async {
    await mount(t);
    await tap(t, 'Choose from photos');
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('avatar-preview')), findsNothing);
    expect(repo.saves, 0);
  });
  testWidgets('cancel while saving remains actionable and cannot link late', (
    t,
  ) async {
    repo.gate = Completer<void>();
    await mount(t);
    await tap(t, 'Choose from photos');
    final f = find.widgetWithText(BondeButton, 'Save photo');
    await t.scrollUntilVisible(
      f,
      180,
      scrollable: find.byType(Scrollable).last,
    );
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await flushAvatar(t);
    final cancel = find.widgetWithText(BondeButton, 'Cancel and return');
    await t.ensureVisible(cancel);
    await t.pump();
    await t.tap(cancel);
    await t.pumpAndSettle();
    repo.gate!.complete();
    await flushAvatar(t);
    expect(find.byType(AvatarEditor), findsNothing);
    expect(profile['avatarUrl'], isNull);
  });
  testWidgets('save failure preserves review and offers explicit retry', (
    t,
  ) async {
    repo.saveError = const FormatException('Synthetic upload failure');
    await mount(t);
    await tap(t, 'Choose from photos');
    await tap(t, 'Save photo');
    expect(find.text('Synthetic upload failure'), findsOneWidget);
    expect(find.byKey(const ValueKey('avatar-preview')), findsOneWidget);
    repo.saveError = null;
    await tap(t, 'Save photo');
    expect(repo.prepares, 1);
    expect(repo.saves, 2);
    expect(find.text('Photo saved'), findsOneWidget);
  });
  testWidgets(
    'uncertain link only checks current profile before another mutation',
    (t) async {
      repo.saveError = const AvatarLinkUnconfirmed();
      await mount(t);
      await tap(t, 'Choose from photos');
      await tap(t, 'Save photo');
      expect(find.text('Save photo'), findsNothing);
      expect(repo.saves, 1);
      profile['avatarUrl'] =
          'https://fixture.example/storage/bonde-avatars/${repo.draft!.path}';
      await tap(t, 'Check photo update');
      expect(repo.saves, 1);
      expect(repo.checks, 1);
      expect(find.text('Photo saved'), findsOneWidget);
    },
  );
  testWidgets('acknowledged save with read failure never uploads again', (
    t,
  ) async {
    repo.readError = StateError('offline');
    await mount(t);
    await tap(t, 'Choose from photos');
    await tap(t, 'Save photo');
    expect(find.text('Photo saved'), findsOneWidget);
    expect(find.text('Save photo'), findsNothing);
    repo.readError = null;
    await tap(t, 'Refresh profile');
    expect(repo.saves, 1);
    expect(find.text('Refresh profile'), findsNothing);
  });
  testWidgets(
    'permission failure waits for native resume and preserves source choice',
    (t) async {
      final selection = Completer<XFile?>();
      await mount(t, picker: () => selection.future);
      await t.tap(find.widgetWithText(BondeButton, 'Choose from photos'));
      await t.pump();
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      selection.completeError(PlatformException(code: 'photo_access_denied'));
      await t.pump();
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await flushAvatar(t);
      expect(find.textContaining('Allow photo access'), findsOneWidget);
      expect(repo.saves, 0);
    },
  );
  testWidgets('covering the editor irreversibly discards the selected photo', (
    t,
  ) async {
    await mount(t);
    await tap(t, 'Choose from photos');
    final nav = Navigator.of(t.element(find.byType(AvatarEditor)));
    unawaited(
      nav.push<void>(
        MaterialPageRoute(
          builder: (_) => const Scaffold(body: Text('Covered')),
        ),
      ),
    );
    await t.pumpAndSettle();
    nav.pop();
    await t.pumpAndSettle();
    expect(find.textContaining('Reopen Profile'), findsOneWidget);
    expect(find.byKey(const ValueKey('avatar-preview')), findsNothing);
    expect(repo.prepares, 0);
  });
  testWidgets('invalid decoded image is rejected before preparing an upload', (
    t,
  ) async {
    await mount(
      t,
      picker: () async => XFile.fromData(
        Uint8List.fromList([1, 2, 3]),
        path: '/tmp/broken.png',
        name: 'broken.png',
      ),
    );
    await tap(t, 'Choose from photos');
    expect(find.byKey(const ValueKey('avatar-preview')), findsNothing);
    expect(repo.prepares, 0);
    expect(find.textContaining('could not be opened'), findsOneWidget);
  });
  testWidgets(
    'avatar edit has a complete minimum touch target and button role',
    (t) async {
      setDesignSize(t);
      final semantics = t.ensureSemantics();
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: ProfileAvatarButton(
                userId: 'owner',
                name: 'Owner',
                url: null,
                refresh: () async {},
              ),
            ),
          ),
        ),
      );
      final f = find.byKey(const ValueKey('change-profile-photo'));
      expect(t.getSize(f).shortestSide, greaterThanOrEqualTo(48));
      expect(find.bySemanticsLabel('Change profile photo'), findsOneWidget);
      semantics.dispose();
    },
  );
  test(
    'square export uses the same reviewed crop and produces distinct pixels',
    () async {
      final image = await AvatarImage.read(photo);
      addTearDown(image.dispose);
      expect(image.crop(x: -1).left, 0);
      expect(image.crop(x: 1).right, 120);
      final left = await image.export(x: -1), right = await image.export(x: 1);
      expect(
        await left.readAsBytes(),
        isNot(equals(await right.readAsBytes())),
      );
      expect(left.name, 'avatar.png');
    },
  );
}

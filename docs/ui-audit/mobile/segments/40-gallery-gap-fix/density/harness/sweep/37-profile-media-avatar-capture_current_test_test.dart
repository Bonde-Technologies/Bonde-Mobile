import '../../../../39-consolidated-final-mobile-fix/harness/sweep/capture_fonts.dart';
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/services/profile_preferences.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/profile/data/profile_repository.dart';
import 'package:bonde/features/profile/presentation/profile_screen.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../../../../../test/features/profile/avatar_handoff_test.dart' as f;
import '../../../../../../../../test/helpers/avatar_fixture.dart';
import '../../../../../../../../test/helpers/passcode_entry_fakes.dart';
import '../../../../32-standalone-frame-reconciliation/harness/captures_test.dart'
    as c;
import '../../../../37-profile-media-avatar/harness/before/lib/features/profile/presentation/profile_screen.dart' as old;

const phase = String.fromEnvironment('PHASE', defaultValue: 'after');
const out = 'docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/37-profile-media-avatar/$phase';
Future<void> snapshot(WidgetTester t, GlobalKey key, String name) async {
  await t.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 35)),
  );
  await t.pump();
  await t.runAsync(() async {
    final im =
        await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary)
            .toImage(pixelRatio: 1);
    final bytes = await im.toByteData(format: ui.ImageByteFormat.png);
    File('$out/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    im.dispose();
  });
  expect(t.takeException(), isNull);
}

Future<void> button(WidgetTester t, String label) async {
  final finder = find.widgetWithText(BondeButton, label);
  await t.scrollUntilVisible(
    finder,
    150,
    scrollable: find.byType(Scrollable).last,
  );
  await t.ensureVisible(finder);
  await t.pump();
  await t.tap(finder);
  await flushAvatar(t);
}

Future<void> top(WidgetTester t) async {
  final scroll = t.state<ScrollableState>(find.byType(Scrollable).last);
  scroll.position.jumpTo(0);
  await t.pump();
}

void main() { setUpAll(loadFallbackFont);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/37-profile-media-avatar/after').createSync(recursive:true);
  WidgetController.hitTestWarningShouldBeFatal = true;
  for (final cfg in c.configs) {
    for (final scene
        in phase == 'before'
            ? ['entry']
            : [
                'entry',
                'choose',
                'preview',
                'controls',
                'uploading',
                'failure',
                'permission',
                'uncertain',
                'saved',
                'return',
              ]) {
      testWidgets('${cfg.name} $scene', (t) async {
        SharedPreferences.setMockInitialValues({});
        await ProfilePreferences.instance.bind(null);
        await ProfilePreferences.instance.bind('owner');
        final session = EntrySession(unlocked: true, id: 'owner');
        final api = f.AvatarApi();
        final profile = <String, dynamic>{
          'id': 'owner',
          'fullName': 'Example Owner',
          'username': 'example',
          'email': 'owner@example.test',
          'phone': '+2348000000000',
          'phoneVerified': true,
          'identityVerified': true,
        };
        final repo = f.AvatarTestRepo(api, profile);
        final photo = (await t.runAsync(avatarFixture))!;
        if (scene == 'uploading') repo.gate = Completer<void>();
        if (scene == 'failure')
          repo.saveError = const FormatException(
            'Photo upload failed. Check your connection and try again.',
          );
        if (scene == 'uncertain')
          repo.saveError = const AvatarLinkUnconfirmed();
        getIt.registerSingleton<ApiClient>(api);
        when(() => api.get<dynamic>(any())).thenAnswer(
          (i) async => f.avatarResponse(
            i.positionalArguments.first == '/profile' ? profile : {},
          ),
        );
        addTearDown(() async {
          await t.pumpWidget(const SizedBox());
          await t.pump();
          if (repo.gate != null && !repo.gate!.isCompleted)
            repo.gate!.complete();
          await session.close();
          await getIt.reset();
          await ProfilePreferences.instance.bind(null);
          PaintingBinding.instance.imageCache.clear();
        });
        await c.setupCapture(t, cfg);
        final key = GlobalKey();
        await t.pumpWidget(
          RepaintBoundary(
            key: key,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: BondeTheme.dark(),
              builder: (_, child) => BlocProvider<SessionCubit>.value(
                value: session.cubit,
                child: child!,
              ),
              home: phase == 'before'
                  ? const old.ProfileScreen(edit: true)
                  : ProfileScreen(
                      edit: true,
                      avatarRepository: repo,
                      avatarPicker: () async {
                        if (scene == 'permission')
                          throw PlatformException(code: 'photo_access_denied');
                        return photo;
                      },
                    ),
            ),
          ),
        );
        await t.pumpAndSettle();
        if (phase == 'after' && scene != 'entry') {
          await t.tap(find.byKey(const ValueKey('change-profile-photo')));
          await t.pumpAndSettle();
          if (scene != 'choose') await button(t, 'Choose from photos');
          if (scene == 'controls') {
            final zoom = find.byKey(const ValueKey('avatar-Zoom'));
            await t.scrollUntilVisible(
              zoom,
              120,
              scrollable: find.byType(Scrollable).last,
            );
            await t.ensureVisible(zoom);
            await t.pump();
            t.widget<Slider>(zoom).onChanged!(1.5);
            await t.pump();
            final save = find.widgetWithText(BondeButton, 'Save photo');
            await t.scrollUntilVisible(
              save,
              150,
              scrollable: find.byType(Scrollable).last,
            );
            await t.ensureVisible(save);
            await t.pump();
          }
          if ([
            'uploading',
            'failure',
            'uncertain',
            'saved',
            'return',
          ].contains(scene))
            await button(t, 'Save photo');
          if (scene == 'return') {
            final file = repo.draft!;
            final decoded = (await t.runAsync(() async {
              final codec = await ui.instantiateImageCodec(file.bytes);
              final image = (await codec.getNextFrame()).image;
              codec.dispose();
              return image;
            }))!;
            final url = profile['avatarUrl']! as String;
            final provider = CachedNetworkImageProvider(url);
            final cacheKey = await provider.obtainKey(ImageConfiguration.empty);
            PaintingBinding.instance.imageCache.putIfAbsent(
              cacheKey,
              () => OneFrameImageStreamCompleter(
                Future.value(ImageInfo(image: decoded)),
              ),
            );
            await button(t, 'Back to Profile');
          }
          if (scene != 'controls') await top(t);
        }
        await snapshot(t, key, '${cfg.name}-$scene');
      });
    }
  }
}

import 'dart:async';
import 'dart:ui' show CheckedState;
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/notifications/push_service.dart';
import 'package:bonde/core/notifications/push_session_sync.dart';
import 'package:bonde/core/services/profile_preferences.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/theme/theme_cubit.dart';
import 'package:bonde/core/utils/date_helpers.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/profile/presentation/profile_session_preferences.dart';
import 'package:bonde/features/profile/presentation/profile_widgets.dart';
import 'package:bonde/features/profile/presentation/settings_screens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../helpers/passcode_entry_fakes.dart';
import '../../helpers/preference_fixture.dart';
import '../../helpers/set_design_size.dart';

class PreferencePush extends Mock implements PushService {}

class PreferenceSync extends Mock implements PushSessionSync {}

void main() {
  late PreferenceApi api;
  late EntrySession session;
  late ThemeCubit theme;
  late PreferencePush push;
  late PreferenceSync sync;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await ProfilePreferences.instance.bind(null);
    await ProfilePreferences.instance.bind('owner');
    api = PreferenceApi();
    session = EntrySession(unlocked: true, id: 'owner');
    theme = ThemeCubit();
    push = PreferencePush();
    sync = PreferenceSync();
    getIt.registerSingleton<ApiClient>(api);
    getIt.registerSingleton<PushService>(push);
    getIt.registerSingleton<PushSessionSync>(sync);
    when(push.checkPermission).thenAnswer((_) async => false);
    when(sync.start).thenAnswer((_) async {});
    when(sync.stop).thenAnswer((_) async {});
    when(() => sync.registered).thenReturn(false);
    when(() => sync.removalUnconfirmed).thenReturn(false);
  });
  tearDown(() async {
    await session.close();
    await theme.close();
    await getIt.reset();
    await ProfilePreferences.instance.bind(null);
  });
  Future<void> mount(WidgetTester t, Widget page) async {
    setDesignSize(t);
    await t.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<SessionCubit>.value(value: session.cubit),
          BlocProvider<ThemeCubit>.value(value: theme),
        ],
        child: MaterialApp(theme: BondeTheme.dark(), home: page),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> tap(WidgetTester t, String text) async {
    final f = find.text(text);
    await t.ensureVisible(f);
    await t.pump();
    await t.tap(f);
    await t.pumpAndSettle();
  }

  testWidgets(
    'appearance save applies acknowledged settings and reports confirmation',
    (t) async {
      await mount(t, const PreferencesScreen(section: 'appearance'));
      await tap(t, 'Light');
      expect(api.writes, [
        {'theme': 'light'},
      ]);
      expect(theme.state, ThemeMode.light);
      expect(ProfilePreferences.instance.value['theme'], 'light');
      expect(find.text('Preferences saved.'), findsOneWidget);
    },
  );
  testWidgets(
    'one pending mutation disables other choices and does not double-submit',
    (t) async {
      api.writeGate = Completer<void>();
      await mount(t, const PreferencesScreen(section: 'appearance'));
      await t.tap(find.text('Light'));
      await t.pump();
      await t.tap(find.text('System'));
      await t.pump();
      expect(api.writes.length, 1);
      api.writeGate!.complete();
      await t.pumpAndSettle();
      expect(theme.state, ThemeMode.light);
    },
  );
  testWidgets(
    'uncertain save checks read-only and failed checks never resend',
    (t) async {
      api.writeError = StateError('offline');
      api.commitOnError = true;
      await mount(t, const PreferencesScreen(section: 'appearance'));
      await tap(t, 'Light');
      expect(find.textContaining('Could not confirm'), findsOneWidget);
      api.readError = StateError('offline');
      await tap(t, 'Check current settings');
      expect(api.writes.length, 1);
      expect(find.textContaining('no update was resent'), findsOneWidget);
      api.readError = null;
      await tap(t, 'Check current settings');
      expect(api.writes.length, 1);
      expect(theme.state, ThemeMode.light);
      expect(find.text('Current preferences confirmed.'), findsOneWidget);
    },
  );
  testWidgets(
    'same-account replacement cannot apply a late preference acknowledgement',
    (t) async {
      api.writeGate = Completer<void>();
      await mount(t, const PreferencesScreen(section: 'appearance'));
      await t.tap(find.text('Light'));
      await t.pump();
      session.revision++;
      session.events.add(session.state);
      await t.pump();
      api.writeGate!.complete();
      await t.pumpAndSettle();
      expect(theme.state, ThemeMode.dark);
      expect(ProfilePreferences.instance.value['theme'], 'dark');
      expect(find.textContaining('Reopen Profile'), findsOneWidget);
    },
  );
  testWidgets(
    'route cover retires a pending preference action even after return',
    (t) async {
      api.writeGate = Completer<void>();
      await mount(t, const PreferencesScreen(section: 'appearance'));
      await t.tap(find.text('Light'));
      await t.pump();
      final nav = Navigator.of(t.element(find.text('Light')));
      unawaited(
        nav.push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('Cover')),
          ),
        ),
      );
      await t.pumpAndSettle();
      nav.pop();
      await t.pump();
      api.writeGate!.complete();
      await t.pumpAndSettle();
      expect(theme.state, ThemeMode.dark);
    },
  );
  testWidgets(
    'language save is disabled until changed and only patches changed fields',
    (t) async {
      api.preferences['timeZone'] = 'Europe/London';
      await mount(t, const LanguageRegionScreen());
      expect(
        t
            .widget<ProfileButton>(
              find.widgetWithText(ProfileButton, 'Save preferences'),
            )
            .onPressed,
        isNull,
      );
      await tap(t, 'Region');
      await tap(t, 'United Kingdom');
      await tap(t, 'Save preferences');
      expect(api.writes, [
        {'region': 'GB'},
      ]);
      expect(api.preferences['timeZone'], 'Europe/London');
      expect(find.text('Preferences saved.'), findsOneWidget);
    },
  );
  testWidgets('language choices explain fixed currency and English fallback', (
    t,
  ) async {
    await mount(t, const LanguageRegionScreen());
    expect(find.textContaining('wallet amounts remain in NGN'), findsOneWidget);
    expect(
      find.textContaining('device language is not supported'),
      findsOneWidget,
    );
    await tap(t, 'Time zone');
    expect(find.text('Europe/London'), findsOneWidget);
    expect(find.text('America/New_York'), findsOneWidget);
  });
  testWidgets(
    'an open regional choice list removes options after session replacement',
    (t) async {
      await mount(t, const LanguageRegionScreen());
      await tap(t, 'Region');
      session.replace(id: 'other');
      await t.pumpAndSettle();
      expect(find.text('United Kingdom'), findsNothing);
      expect(find.textContaining('Close this list'), findsOneWidget);
      expect(api.writes, isEmpty);
    },
  );
  testWidgets(
    'initial push state never implies delivery while OS permission is denied',
    (t) async {
      await mount(t, const PreferencesScreen(section: 'notifications'));
      final row = find.ancestor(
        of: find.text('Push notifications'),
        matching: find.byType(ProfileTile),
      );
      expect(
        t
            .widget<ProfileSwitch>(
              find.descendant(of: row, matching: find.byType(ProfileSwitch)),
            )
            .value,
        isFalse,
      );
      expect(
        find.textContaining('Device notifications are blocked'),
        findsOneWidget,
      );
      verifyNever(push.requestPermission);
      verifyNever(sync.start);
    },
  );
  testWidgets(
    'push denial never saves enabled or requests permission implicitly',
    (t) async {
      await ProfilePreferences.instance.local('pushEnabled', false);
      await mount(t, const PreferencesScreen(section: 'notifications'));
      final row = find.ancestor(
        of: find.text('Push notifications'),
        matching: find.byType(ProfileTile),
      );
      await t.tap(
        find.descendant(of: row, matching: find.byType(ProfileSwitch)),
      );
      await t.pumpAndSettle();
      expect(ProfilePreferences.instance.value['pushEnabled'], false);
      expect(
        find.text(
          'Notifications are blocked or not allowed yet. Enable Bonde notifications in device settings, then try again.',
        ),
        findsOneWidget,
      );
      verifyNever(push.requestPermission);
      verifyNever(sync.start);
    },
  );
  testWidgets('failed push registration never presents a successful enable', (
    t,
  ) async {
    when(push.checkPermission).thenAnswer((_) async => true);
    await ProfilePreferences.instance.local('pushEnabled', false);
    await mount(t, const PreferencesScreen(section: 'notifications'));
    final row = find.ancestor(
      of: find.text('Push notifications'),
      matching: find.byType(ProfileTile),
    );
    await t.tap(find.descendant(of: row, matching: find.byType(ProfileSwitch)));
    await t.pumpAndSettle();
    expect(ProfilePreferences.instance.value['pushEnabled'], false);
    expect(
      find.textContaining('registration could not be confirmed'),
      findsOneWidget,
    );
  });
  testWidgets('Settings refreshes the regional summary on owned return', (
    t,
  ) async {
    final router = GoRouter(
      initialLocation: '/app/profile/settings',
      routes: [
        GoRoute(
          path: '/app/profile/settings',
          builder: (_, _) => const SettingsScreen(),
        ),
        GoRoute(
          path: '/app/profile/language',
          builder: (_, _) => const LanguageRegionScreen(),
        ),
      ],
    );
    addTearDown(router.dispose);
    setDesignSize(t);
    await t.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<SessionCubit>.value(value: session.cubit),
          BlocProvider<ThemeCubit>.value(value: theme),
        ],
        child: MaterialApp.router(
          theme: BondeTheme.dark(),
          routerConfig: router,
        ),
      ),
    );
    await t.pumpAndSettle();
    await tap(t, 'Language & region');
    await tap(t, 'Region');
    await tap(t, 'United Kingdom');
    await tap(t, 'Save preferences');
    router.pop();
    await t.pumpAndSettle();
    expect(find.text('English · GB'), findsOneWidget);
  });
  testWidgets(
    'slow session bootstrap cannot replace a newer saved preference',
    (t) async {
      api.readGate = Completer<void>();
      await mount(
        t,
        const ProfileSessionPreferences(child: Scaffold(body: Text('Shell'))),
      );
      await ProfilePreferences.instance.update({'theme': 'light'});
      api.readGate!.complete();
      await t.pumpAndSettle();
      expect(ProfilePreferences.instance.value['theme'], 'light');
      expect(theme.state, ThemeMode.light);
      await t.pumpWidget(const SizedBox());
    },
  );
  testWidgets('same-account revision retires an earlier bootstrap read', (
    t,
  ) async {
    api.readGate = Completer<void>();
    await mount(
      t,
      const ProfileSessionPreferences(child: Scaffold(body: Text('Shell'))),
    );
    api.preferences['theme'] = 'light';
    session.revision++;
    session.events.add(session.state);
    await t.pumpAndSettle();
    api.readGate!.complete();
    await t.pumpAndSettle();
    expect(api.reads, 2);
    expect(ProfilePreferences.instance.value['theme'], 'light');
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('theme radio exposes checked state and a minimum48px target', (
    t,
  ) async {
    final semantics = t.ensureSemantics();
    await mount(t, const PreferencesScreen(section: 'appearance'));
    final label = find.text('Light');
    final tile = find.ancestor(of: label, matching: find.byType(ProfileTile));
    expect(t.getSize(tile).height, greaterThanOrEqualTo(48));
    expect(
      t.getSemantics(label).getSemanticsData().flagsCollection.isChecked,
      CheckedState.isFalse,
    );
    semantics.dispose();
  });
  for (final seconds in [0, 30]) {
    testWidgets('auto-lock $seconds does not lock on an immediate resume', (
      t,
    ) async {
      api.preferences['autoLockSeconds'] = seconds;
      await mount(
        t,
        const ProfileSessionPreferences(child: Scaffold(body: Text('Shell'))),
      );
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pumpAndSettle();
      verifyNever(session.cubit.lockPasscodeForInactivity);
      await t.pumpWidget(const SizedBox());
    });
  }
  for (final row in [
    ('Europe/London', 1, 0),
    ('America/New_York', -4, -5),
    ('Africa/Lagos', 1, 1),
  ]) {
    test('saved ${row.$1} honors summer and winter offsets', () async {
      await ProfilePreferences.instance.update({'timeZone': row.$1});
      final summer = DateHelpers.display(DateTime.utc(2026, 7, 1, 12));
      final winter = DateHelpers.display(DateTime.utc(2026, 1, 1, 12));
      expect(summer.timeZoneOffset.inHours, row.$2);
      expect(winter.timeZoneOffset.inHours, row.$3);
      expect(summer.hour, 12 + row.$2);
    });
  }
}

import 'dart:async';
import 'dart:typed_data';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/profile_preferences.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/profile/data/profile_repository.dart';
import 'package:bonde/features/profile/data/profile_request_scope.dart';
import 'package:bonde/features/profile/presentation/plan_screens.dart';
import 'package:bonde/features/profile/presentation/profile_screen.dart';
import 'package:bonde/features/profile/presentation/profile_widgets.dart';
import 'package:bonde/features/profile/presentation/purchase_screen.dart';
import 'package:bonde/features/profile/presentation/security_screens.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../helpers/asset_mock.dart';
import '../../helpers/mock_adapter.dart';
import '../../helpers/passcode_entry_fakes.dart';

class Api extends Mock implements ApiClient {}

class HeldUpload extends MockAdapter {
  HeldUpload(this.wait) : super((_) => jsonResponse({}));
  final Future<void>? wait;
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    await wait;
    return jsonResponse({});
  }
}

Response<dynamic> response(Object? data) =>
    Response<dynamic>(requestOptions: RequestOptions(), data: data);
void main() {
  late Api api;
  late EntrySession owner;
  late Map<String, dynamic> profile, catalog;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await ProfilePreferences.instance.bind(null);
    await ProfilePreferences.instance.bind('owner');
    owner = EntrySession(unlocked: true, id: 'owner');
    when(owner.cubit.refreshProfileNow).thenAnswer((_) async {});
    api = Api();
    getIt.registerSingleton<ApiClient>(api);
    profile = {
      'id': 'owner',
      'fullName': 'Example Owner',
      'email': 'owner@example.test',
      'phone': '+2348000000000',
      'phoneVerified': true,
    };
    catalog = {
      'free': {'welcomeCredits': 10},
      'premium': {'id': 'premium-monthly', 'amount': '6000.00', 'credits': 100},
      'annual': {
        'id': 'premium-annual',
        'amount': '72000.00',
        'monthlyCredits': 37,
        'credits': 444,
      },
      'packs': [
        {'id': 'pack-50', 'amount': '6000.00', 'credits': 50},
      ],
      'billingEnabled': true,
      'methods': {'wallet': true, 'bankTransfer': false, 'card': false},
    };
    when(() => api.get<dynamic>(any())).thenAnswer(
      (call) async => response(switch (call.positionalArguments.first) {
        '/profile' => {...profile},
        '/billing/catalog' => catalog,
        '/billing/summary' => {
          'plan': 'FREE',
          'welcomeAllowance': 10,
          'credits': {'total': 10},
        },
        _ => <String, dynamic>{},
      }),
    );
    when(() => api.patch<dynamic>(any(), data: any(named: 'data'))).thenAnswer((
      call,
    ) async {
      profile = {
        ...profile,
        ...(call.namedArguments[#data] as Map<String, dynamic>),
        'phoneVerified': false,
      };
      return response(<String, dynamic>{});
    });
  });
  tearDown(() async {
    await owner.close();
    await getIt.reset();
    await ProfilePreferences.instance.bind(null);
  });
  Future<void> mount(WidgetTester t, Widget screen) async {
    mockImageAssets(t);
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      BlocProvider<SessionCubit>.value(
        value: owner.cubit,
        child: MaterialApp(theme: BondeTheme.dark(), home: screen),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> cacheWallet() => ProfilePreferences.instance.local(
    'purchase.pack-50',
    {'key': 'stable-purchase-key', 'method': 'WALLET'},
  );
  Finder pay() => find.byWidgetPredicate(
    (w) => w is BondeButton && w.label == 'Pay ₦6,000.00',
  );
  testWidgets('new phone is verified even when the old number was verified', (
    t,
  ) async {
    mockImageAssets(t);
    final router = GoRouter(
      initialLocation: '/edit',
      routes: [
        GoRoute(
          path: '/edit',
          builder: (_, _) => const ProfileScreen(edit: true),
        ),
        GoRoute(
          path: AppRoutes.phoneVerification,
          builder: (_, _) => const Scaffold(body: Text('Verify the new phone')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await t.pumpWidget(
      BlocProvider<SessionCubit>.value(
        value: owner.cubit,
        child: MaterialApp.router(
          theme: BondeTheme.dark(),
          routerConfig: router,
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Phone number'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).last, '+2348098765432');
    await t.tap(find.text('Save changes'));
    await t.pumpAndSettle();
    expect(profile['phoneVerified'], false);
    expect(find.text('Verify the new phone'), findsOneWidget);
    verify(owner.cubit.refreshProfileNow).called(1);
  });
  testWidgets('billing-disabled cached wallet cannot submit', (t) async {
    await cacheWallet();
    catalog['billingEnabled'] = false;
    await mount(t, const PurchaseScreen(productId: 'pack-50'));
    expect(t.widget<BondeButton>(pay()).onPressed, isNull);
    verifyNever(() => api.post<dynamic>(any(), data: any(named: 'data')));
  });
  testWidgets('unavailable wallet method cannot submit', (t) async {
    await cacheWallet();
    (catalog['methods'] as Map)['wallet'] = false;
    await mount(t, const PurchaseScreen(productId: 'pack-50'));
    expect(t.widget<BondeButton>(pay()).onPressed, isNull);
  });
  testWidgets('billing is rechecked inside a previously enabled callback', (
    t,
  ) async {
    await cacheWallet();
    await mount(t, const PurchaseScreen(productId: 'pack-50'));
    final action = t.widget<BondeButton>(pay()).onPressed!;
    catalog['billingEnabled'] = false;
    action();
    await t.pump();
    verifyNever(() => api.post<dynamic>(any(), data: any(named: 'data')));
  });
  testWidgets('annual notice and benefits use the same catalog allowance', (
    t,
  ) async {
    await mount(t, const PlanScreen());
    await t.tap(find.text('Annual billing'));
    await t.pumpAndSettle();
    expect(
      find.textContaining('37 AI credits are released each month'),
      findsOneWidget,
    );
    expect(find.text('37 AI credits each month'), findsOneWidget);
    expect(find.textContaining('100 AI credits are released'), findsNothing);
  });
  testWidgets('missing authenticated session fails closed', (t) async {
    mockImageAssets(t);
    await t.pumpWidget(
      MaterialApp(
        home: ProfilePage(
          title: 'Private',
          load: (r) => r.get('/profile'),
          builder: (_, p, _, _) => Text('${p['fullName']}'),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Example Owner'), findsNothing);
    verifyNever(() => api.get<dynamic>('/profile'));
  });
  testWidgets('late profile response never renders after account replacement', (
    t,
  ) async {
    final gate = Completer<Response<dynamic>>();
    when(() => api.get<dynamic>('/profile')).thenAnswer((_) => gate.future);
    mockImageAssets(t);
    await t.pumpWidget(
      BlocProvider<SessionCubit>.value(
        value: owner.cubit,
        child: MaterialApp(
          home: ProfilePage(
            title: 'Private',
            load: (r) => r.get('/profile'),
            builder: (_, p, _, _) => Text('${p['fullName']}'),
          ),
        ),
      ),
    );
    await t.pump();
    owner.replace(id: 'other');
    await t.pump();
    gate.complete(response(profile));
    await t.pumpAndSettle();
    expect(find.text('Example Owner'), findsNothing);
    expect(find.textContaining('Your session changed'), findsOneWidget);
  });
  testWidgets(
    'loaded private data and footer retire irreversibly on account change',
    (t) async {
      await mount(
        t,
        ProfilePage(
          title: 'Private',
          load: (r) => r.get('/profile'),
          builder: (_, p, _, _) => Text('${p['fullName']}'),
          footer: (_, _, _, _) => const Text('Private action'),
        ),
      );
      expect(find.text('Example Owner'), findsOneWidget);
      owner.replace(id: 'other');
      await t.pump();
      owner.state = EntrySession.ready(id: 'owner', unlocked: true);
      owner.events.add(owner.state);
      await t.pumpAndSettle();
      expect(find.text('Example Owner'), findsNothing);
      expect(find.text('Private action'), findsNothing);
    },
  );
  testWidgets('another account profile payload is rejected', (t) async {
    profile['id'] = 'other';
    await mount(t, const ProfileScreen(edit: true));
    expect(find.text('Example Owner'), findsNothing);
    expect(find.textContaining('Your session changed'), findsOneWidget);
  });
  testWidgets('wrong product order is never rendered or confirmed', (t) async {
    await ProfilePreferences.instance.local('purchase.pack-50', {
      'key': 'stable',
      'id': 'order',
      'method': 'WALLET',
    });
    when(() => api.get<dynamic>('/billing/orders/order')).thenAnswer(
      (_) async => response({
        'id': 'order',
        'productId': 'premium-monthly',
        'status': 'SUCCESS',
        'amount': '6000.00',
      }),
    );
    await mount(t, const PurchaseScreen(productId: 'pack-50'));
    expect(find.textContaining('could not be verified'), findsOneWidget);
    expect(find.text('Successful'), findsNothing);
    verifyNever(() => api.post<dynamic>(any(), data: any(named: 'data')));
  });
  testWidgets('malformed remembered purchase falls back without crashing', (
    t,
  ) async {
    await ProfilePreferences.instance.local('purchase.pack-50', {
      'key': 12,
      'id': false,
      'method': 7,
    });
    await mount(t, const PurchaseScreen(productId: 'pack-50'));
    expect(t.takeException(), isNull);
    expect(find.text('Bonde wallet'), findsOneWidget);
  });
  testWidgets(
    'duplicate intent creates one order; disposal prevents confirmation',
    (t) async {
      await cacheWallet();
      final gate = Completer<Response<dynamic>>();
      when(
        () => api.post<dynamic>('/billing/orders', data: any(named: 'data')),
      ).thenAnswer((_) => gate.future);
      await mount(t, const PurchaseScreen(productId: 'pack-50'));
      final submit = t.widget<BondeButton>(pay()).onPressed!;
      submit();
      submit();
      await t.pump();
      verify(
        () => api.post<dynamic>('/billing/orders', data: any(named: 'data')),
      ).called(1);
      await t.pumpWidget(const SizedBox.shrink());
      gate.complete(
        response({'id': 'order', 'productId': 'pack-50', 'status': 'PENDING'}),
      );
      await t.pumpAndSettle();
      verifyNever(
        () => api.post<dynamic>(
          '/billing/orders/order/confirm',
          data: any(named: 'data'),
        ),
      );
      expect(
        (ProfilePreferences.instance.value['purchase.pack-50'] as Map)['key'],
        'stable-purchase-key',
      );
      expect(
        (ProfilePreferences.instance.value['purchase.pack-50'] as Map)['id'],
        isNull,
      );
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('passcode input cannot continue under a replacement account', (
    t,
  ) async {
    var submits = 0;
    await mount(
      t,
      Scaffold(
        body: ProfilePasscode(
          onSubmit: (_) async {
            submits++;
          },
        ),
      ),
    );
    await t.tap(find.text('1'));
    await t.pump();
    owner.replace(id: 'other');
    await t.pumpAndSettle();
    expect(find.text('2'), findsNothing);
    expect(submits, 0);
    expect(find.textContaining('Your session changed'), findsOneWidget);
  });
  test(
    'request scope blocks before dispatch and after a delayed response',
    () async {
      var active = false;
      final repository = ProfileRepository(
        api,
        scope: ProfileRequestScope(() => active),
      );
      await expectLater(
        repository.get('/private'),
        throwsA(isA<ProfileRequestRetired>()),
      );
      verifyNever(() => api.get<dynamic>('/private'));
      active = true;
      final gate = Completer<Response<dynamic>>();
      when(() => api.get<dynamic>('/private')).thenAnswer((_) => gate.future);
      final request = repository.get('/private');
      active = false;
      gate.complete(response({'private': 'old'}));
      await expectLater(request, throwsA(isA<ProfileRequestRetired>()));
    },
  );
  for (final stage in ['sign', 'upload']) {
    test(
      'avatar $stage continuation stops before linking another account',
      () async {
        var active = true;
        final gate = Completer<void>();
        final adapter = HeldUpload(stage == 'upload' ? gate.future : null);
        final upload = Dio()..httpClientAdapter = adapter;
        addTearDown(() => upload.close(force: true));
        when(
          () => api.post<dynamic>(
            '/storage/upload-url',
            data: any(named: 'data'),
          ),
        ).thenAnswer((_) async {
          if (stage == 'sign') {
            await gate.future;
          }
          return response({'uploadUrl': 'https://storage.example.test/avatar'});
        });
        final repo = ProfileRepository(
          api,
          uploadClient: upload,
          scope: ProfileRequestScope(() => active, account: 'owner'),
        );
        final operation = repo.avatar(
          'owner',
          XFile.fromData(
            Uint8List.fromList([1, 2, 3]),
            name: 'photo.png',
            path: '/tmp/photo.png',
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 20));
        active = false;
        gate.complete();
        await expectLater(operation, throwsA(isA<ProfileRequestRetired>()));
        verifyNever(
          () => api.patch<dynamic>('/profile/avatar', data: any(named: 'data')),
        );
        if (stage == 'sign') expect(adapter.requests, isEmpty);
      },
    );
  }
  test(
    'retired preference intent cannot write into the next account cache',
    () async {
      final scope = ProfileRequestScope(() => false, account: 'owner');
      await ProfilePreferences.instance.bind('other');
      await expectLater(
        scope.run(() => profileLocal('hideBalances', true)),
        throwsA(isA<ProfileRequestRetired>()),
      );
      expect(ProfilePreferences.instance.value['hideBalances'], isNull);
    },
  );
  testWidgets('initial preference load cannot write into a replacement cache', (
    t,
  ) async {
    final gate = Completer<void>();
    when(
      () => api.get<dynamic>('/old-preferences'),
    ).thenAnswer((_) async => response({'hideBalances': true}));
    mockImageAssets(t);
    await t.pumpWidget(
      BlocProvider<SessionCubit>.value(
        value: owner.cubit,
        child: MaterialApp(
          home: ProfilePage(
            title: 'Preferences',
            load: (r) async {
              final values = await r.get('/old-preferences');
              await gate.future;
              await profilePreferencesUpdate(values);
              return values;
            },
            builder: (_, _, _, _) => const Text('Loaded preferences'),
          ),
        ),
      ),
    );
    await t.pump();
    owner.replace(id: 'other');
    await ProfilePreferences.instance.bind('other');
    gate.complete();
    await t.pumpAndSettle();
    expect(ProfilePreferences.instance.value['hideBalances'], isNull);
    expect(find.text('Loaded preferences'), findsNothing);
  });
  test('friendly device labels preserve uncertainty', () {
    expect(profileDeviceName('Bonde/1.0 (iPhone; iOS 18)'), 'iPhone');
    expect(
      profileDeviceName('Bonde/1.0 (Infinix; Android 14)'),
      'Android device',
    );
    expect(profileDeviceName('unknown raw headers'), 'Other device');
  });
}

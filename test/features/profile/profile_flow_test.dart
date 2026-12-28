import 'dart:async';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/profile_preferences.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/theme/theme_cubit.dart';
import 'package:bonde/core/widgets/skeleton.dart';
import 'package:bonde/features/profile/presentation/billing_screens.dart';
import 'package:bonde/features/profile/presentation/profile_screen.dart';
import 'package:bonde/features/profile/presentation/profile_widgets.dart';
import 'package:bonde/features/profile/presentation/security_screens.dart';
import 'package:bonde/features/profile/presentation/settings_screens.dart';
import 'package:bonde/features/profile/presentation/support_screens.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../helpers/asset_mock.dart';
import '../../helpers/finance_owner_fixture.dart';

class _Api extends Mock implements ApiClient {}

const _profile = {
  'id': 'owner',
  'fullName': 'Test User',
  'email': 'test@example.com',
  'identityVerified': false,
};
const _catalog = {
  'free': {'welcomeCredits': 10},
  'premium': {'id': 'premium-monthly', 'amount': '6000.00', 'credits': 100},
  'annual': {
    'id': 'premium-annual',
    'amount': '72000.00',
    'credits': 1200,
    'monthlyCredits': 100,
  },
  'packs': [
    {'id': 'starter-10', 'amount': '5000.00', 'credits': 10},
    {'id': 'pack-50', 'amount': '6000.00', 'credits': 50},
    {'id': 'pack-60', 'amount': '6500.00', 'credits': 60},
    {'id': 'pack-70', 'amount': '7000.00', 'credits': 70},
  ],
  'billingEnabled': true,
  'methods': {'wallet': true, 'card': false, 'bankTransfer': false},
  'legal': {'terms': 'https://www.usebonde.com'},
};
const _summary = {
  'welcomeAllowance': 10,
  'renewalRequiresReview': false,
  'plan': 'FREE',
  'billingEmail': 'test@example.com',
  'periodEnd': null,
  'cancelAtPeriodEnd': false,
  'activeCardLimit': 3,
  'credits': <String, dynamic>{
    'welcome': 10,
    'plan': 0,
    'purchased': 0,
    'granted': 0,
    'used': 0,
    'total': 10,
  },
};

void main() {
  late _Api api;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await ProfilePreferences.instance.bind(null);
    await ProfilePreferences.instance.bind('owner');
    api = _Api();
    getIt.registerSingleton<ApiClient>(api);
    when(() => api.get<dynamic>(any())).thenAnswer((i) async {
      final path = i.positionalArguments.first as String;
      return Response<dynamic>(
        requestOptions: RequestOptions(path: path),
        data: switch (path) {
          '/profile' => _profile,
          '/billing/summary' => _summary,
          '/billing/catalog' => _catalog,
          '/profile/preferences' => {'theme': 'dark', 'hideBalances': false},
          _ => <String, dynamic>{},
        },
      );
    });
  });
  tearDown(() async {
    await getIt.reset();
    await ProfilePreferences.instance.bind(null);
  });
  Future<void> pump(
    WidgetTester tester,
    Widget screen, {
    Size size = const Size(390, 844),
    ThemeData? theme,
  }) async {
    mockImageAssets(tester);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => ThemeCubit(),
        child: ownedFinance(
          MaterialApp(
            theme: theme ?? BondeTheme.dark(),
            home: MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: const TextScaler.linear(1.3),
              ),
              child: screen,
            ),
          ),
          id: 'owner',
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
  }

  Future<void> openSupportForm(WidgetTester tester) async {
    when(() => api.get<dynamic>('/profile/support')).thenAnswer(
      (_) async => Response<dynamic>(
        requestOptions: RequestOptions(path: '/profile/support'),
        data: <dynamic>[],
      ),
    );
    await pump(tester, const SupportScreen());
    await tester.ensureVisible(find.text('Contact support'));
    await tester.tap(find.text('Contact support'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Send request'));
  }

  testWidgets(
    'support sheet keeps empty-form validation visible until edited without sending',
    (tester) async {
      await openSupportForm(tester);
      await tester.tap(find.text('Send request'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      expect(
        find.text('Enter a subject and describe what happened.').hitTestable(),
        findsOneWidget,
      );
      verifyNever(
        () => api.post<dynamic>('/profile/support', data: any(named: 'data')),
      );
      final subject = find.descendant(
        of: find.byWidgetPredicate(
          (w) => w is BondeTextField && w.label == 'Subject',
        ),
        matching: find.byType(TextField),
      );
      await tester.ensureVisible(subject);
      await tester.enterText(subject, 'Sandbox validation');
      await tester.pump();
      expect(
        find.text('Enter a subject and describe what happened.'),
        findsNothing,
      );
    },
  );

  testWidgets(
    'support sheet keeps a failed request visible and its draft editable',
    (tester) async {
      when(
        () => api.post<dynamic>('/profile/support', data: any(named: 'data')),
      ).thenThrow(
        const ApiFailure(
          kind: FailureKind.server,
          message: 'Support is unavailable. Please retry.',
        ),
      );
      await openSupportForm(tester);
      for (final field in [
        ('Subject', 'Sandbox validation'),
        (
          'How can we help?',
          'A synthetic request used only in this widget test.',
        ),
      ]) {
        final input = find.descendant(
          of: find.byWidgetPredicate(
            (w) => w is BondeTextField && w.label == field.$1,
          ),
          matching: find.byType(TextField),
        );
        await tester.ensureVisible(input);
        await tester.enterText(input, field.$2);
      }
      await tester.ensureVisible(find.text('Send request'));
      await tester.tap(find.text('Send request'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      expect(
        find.text('Support is unavailable. Please retry.').hitTestable(),
        findsOneWidget,
      );
      expect(find.text('Sandbox validation'), findsOneWidget);
      expect(find.text('Send request'), findsOneWidget);
      verify(
        () => api.post<dynamic>('/profile/support', data: any(named: 'data')),
      ).called(1);
    },
  );

  testWidgets('direct profile entry provides a Home return', (tester) async {
    mockImageAssets(tester);
    final router = GoRouter(
      initialLocation: AppRoutes.profile,
      routes: [
        GoRoute(
          path: AppRoutes.profile,
          builder: (_, _) => const ProfileScreen(),
        ),
        GoRoute(
          path: AppRoutes.home,
          builder: (_, _) => const Scaffold(body: Text('Home destination')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ownedFinance(
        MaterialApp.router(theme: BondeTheme.dark(), routerConfig: router),
        id: 'owner',
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Home destination'), findsOneWidget);
  });

  testWidgets('profile loads actual account and opens the edit flow', (
    tester,
  ) async {
    mockImageAssets(tester);
    final router = GoRouter(
      initialLocation: '/app/profile',
      routes: [
        GoRoute(path: '/app/profile', builder: (_, _) => const ProfileScreen()),
        GoRoute(
          path: '/app/profile/edit',
          builder: (_, _) => const Scaffold(body: Text('Edit destination')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ownedFinance(
        MaterialApp.router(theme: BondeTheme.dark(), routerConfig: router),
        id: 'owner',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('test@example.com'), findsOneWidget);
    expect(find.text('Test User'), findsOneWidget);
    await tester.tap(find.text('Edit profile'));
    await tester.pumpAndSettle();
    expect(find.text('Edit destination'), findsOneWidget);
  });
  testWidgets(
    'annual Premium shows the yearly price and monthly credit cadence',
    (tester) async {
      await pump(tester, const PlanScreen());
      await tester.tap(find.text('Annual billing'));
      await tester.pumpAndSettle();
      expect(find.text('₦72,000.00 / year'), findsOneWidget);
      expect(find.text('100 AI credits each month'), findsOneWidget);
      await pump(tester, const UpgradeScreen(annual: true));
      expect(find.text('BONDE Premium · Annual'), findsOneWidget);
      expect(find.textContaining('100 AI credits each month.'), findsOneWidget);
      expect(find.textContaining('₦72,000.00/year'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('annual subscriber billing summary uses the annual tariff', (
    tester,
  ) async {
    when(() => api.get<dynamic>('/billing/summary')).thenAnswer(
      (_) async => Response<dynamic>(
        requestOptions: RequestOptions(),
        data: {..._summary, 'plan': 'PREMIUM', 'billingInterval': 'ANNUAL'},
      ),
    );
    await pump(tester, const BillingScreen());
    expect(find.textContaining('₦72,000.00/year.'), findsOneWidget);
    expect(find.textContaining('₦6,000.00/month.'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'bank-transfer selection uses hosted checkout instead of raw card fields',
    (tester) async {
      when(() => api.get<dynamic>('/billing/catalog')).thenAnswer(
        (_) async => Response<dynamic>(
          requestOptions: RequestOptions(path: '/billing/catalog'),
          data: {
            ..._catalog,
            'packs': [
              {
                ...(_catalog['packs'] as List).first as Map<String, dynamic>,
                'bankTransferQuote': {
                  'productAmount': '5000.00',
                  'totalToSend': '5109.86',
                  'flutterwaveFee': '102.20',
                  'vat': '7.66',
                },
              },
            ],
            'methods': {'wallet': true, 'bankTransfer': true, 'card': false},
          },
        ),
      );
      await pump(tester, const PurchaseScreen(productId: 'starter-10'));
      await tester.ensureVisible(find.text('Bank transfer'));
      await tester.tap(find.text('Bank transfer'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Transfer from your bank using the displayed account details',
        ),
        findsOneWidget,
      );
      expect(find.text('Flutterwave fee'), findsOneWidget);
      expect(find.text('VAT on processing fee'), findsOneWidget);
      expect(find.text('₦5,109.86'), findsOneWidget);
      expect(find.text('₦102.20'), findsOneWidget);
      expect(find.text('₦7.66'), findsOneWidget);
      expect(find.text('Card Number'), findsNothing);
      expect(find.text('CVV'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('an unavailable annual offer cannot crash or start a purchase', (
    tester,
  ) async {
    when(() => api.get<dynamic>('/billing/catalog')).thenAnswer(
      (_) async => Response<dynamic>(
        requestOptions: RequestOptions(path: '/billing/catalog'),
        data: {..._catalog, 'annual': null},
      ),
    );
    await pump(tester, const UpgradeScreen(annual: true));
    expect(find.text('This plan is currently unavailable.'), findsOneWidget);
    expect(find.text('Upgrade to Premium'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'changing an unpaid wallet purchase cancels the existing order first',
    (tester) async {
      await ProfilePreferences.instance.local('purchase.starter-10', {
        'key': 'purchase-key',
        'id': 'pending-order',
        'method': 'WALLET',
      });
      final pending = {
        'id': 'pending-order',
        'productId': 'starter-10',
        'status': 'PENDING',
        'paymentMethod': 'WALLET',
      };
      when(() => api.get<dynamic>('/billing/orders/pending-order')).thenAnswer(
        (_) async => Response(requestOptions: RequestOptions(), data: pending),
      );
      when(
        () => api.post<dynamic>(
          '/billing/orders/pending-order/cancel',
          data: any(named: 'data'),
        ),
      ).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(),
          data: {...pending, 'status': 'CANCELLED'},
        ),
      );
      await pump(tester, const PurchaseScreen(productId: 'starter-10'));
      await tester.ensureVisible(find.text('Change'));
      await tester.tap(find.text('Change'));
      await tester.pumpAndSettle();
      verify(
        () => api.post<dynamic>(
          '/billing/orders/pending-order/cancel',
          data: any(named: 'data'),
        ),
      ).called(1);
      expect(find.text('Choose payment method'), findsOneWidget);
      expect(
        (ProfilePreferences.instance.value['purchase.starter-10']
            as Map)['method'],
        isNull,
      );
    },
  );
  testWidgets(
    'a pending confirmation never reports failure or offers a new payment',
    (tester) async {
      final pending = <String, dynamic>{
        'id': 'pending-transfer',
        'productId': 'starter-10',
        'status': 'PENDING',
        'paymentMethod': 'BANK_TRANSFER',
        'amount': '5000.00',
        'credits': 10,
      };
      await ProfilePreferences.instance.local('purchase.starter-10', {
        'key': 'same-purchase-key',
        'id': 'pending-transfer',
        'method': 'BANK_TRANSFER',
      });
      when(() => api.get<dynamic>('/billing/catalog')).thenAnswer(
        (_) async => Response<dynamic>(
          requestOptions: RequestOptions(),
          data: {
            ..._catalog,
            'methods': {'wallet': true, 'bankTransfer': true},
          },
        ),
      );
      when(
        () => api.get<dynamic>('/billing/orders/pending-transfer'),
      ).thenAnswer(
        (_) async =>
            Response<dynamic>(requestOptions: RequestOptions(), data: pending),
      );
      when(
        () => api.post<dynamic>(
          '/billing/orders/pending-transfer/confirm',
          data: any(named: 'data'),
        ),
      ).thenAnswer(
        (_) async =>
            Response<dynamic>(requestOptions: RequestOptions(), data: pending),
      );
      await pump(tester, const PurchaseScreen(productId: 'starter-10'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Resume checkout'));
      await tester.tap(find.text('Resume checkout'));
      await tester.pumpAndSettle();
      for (final digit in ['1', '2', '3', '4']) {
        await tester.tap(find.text(digit));
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(find.text('Payment failed'), findsNothing);
      expect(find.text('Retry payment'), findsNothing);
      expect(find.text('Resume checkout'), findsOneWidget);
      expect(
        find.text(
          'Payment is still pending. Resume this checkout or check its status before making another purchase.',
        ),
        findsOneWidget,
      );
      verifyNever(
        () => api.post<dynamic>('/billing/orders', data: any(named: 'data')),
      );
      expect(
        (ProfilePreferences.instance.value['purchase.starter-10'] as Map)['id'],
        'pending-transfer',
      );
    },
  );

  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(1024, 1366),
  ]) {
    testWidgets('plan, credits and packs fit $size with accessibility text', (
      tester,
    ) async {
      for (final screen in [
        const PlanScreen(),
        const CreditsScreen(),
        const CreditPacksScreen(),
        const BillingScreen(),
        const SettingsScreen(),
        const PurchaseScreen(productId: 'pack-50'),
      ]) {
        await pump(tester, screen, size: size);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      }
    });
  }
  testWidgets(
    'plan offers use current server allowances while old welcome balances remain visible',
    (tester) async {
      when(() => api.get<dynamic>('/billing/summary')).thenAnswer(
        (_) async => Response<dynamic>(
          requestOptions: RequestOptions(path: '/billing/summary'),
          data: {
            ..._summary,
            'credits': <String, dynamic>{
              ...Map<String, dynamic>.from(_summary['credits'] as Map),
              'welcome': 100,
              'total': 100,
            },
          },
        ),
      );
      await pump(tester, const PlanScreen());
      expect(
        find.text(
          '10 one-time welcome credits for new accounts; no monthly renewal',
        ),
        findsOneWidget,
      );
      expect(
        find.text('100 AI credits per monthly billing period'),
        findsOneWidget,
      );
      await pump(tester, const CreditsScreen());
      expect(find.text('100'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('billing explains why old Premium offers need review', (
    tester,
  ) async {
    when(() => api.get<dynamic>('/billing/summary')).thenAnswer(
      (_) async => Response<dynamic>(
        requestOptions: RequestOptions(path: '/billing/summary'),
        data: {..._summary, 'renewalRequiresReview': true},
      ),
    );
    await pump(tester, const BillingScreen());
    expect(
      find.text(
        'Your previous Premium offer will not auto-renew. Review the current plan before subscribing again.',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets('API loading uses skeletons and errors remain refreshable', (
    tester,
  ) async {
    final completer = Completer<Response<dynamic>>();
    when(
      () => api.get<dynamic>('/profile'),
    ).thenAnswer((_) => completer.future);
    await pump(tester, const ProfileScreen());
    expect(find.byType(SkeletonBox), findsWidgets);
    completer.completeError(
      const ApiFailure(kind: FailureKind.network, message: 'Offline'),
    );
    await tester.pump();
    expect(find.text('Offline'), findsOneWidget);
    expect(find.byType(RefreshIndicator), findsOneWidget);
    when(() => api.get<dynamic>('/profile')).thenAnswer(
      (_) async => Response(requestOptions: RequestOptions(), data: _profile),
    );
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('test@example.com'), findsOneWidget);
  });
  testWidgets(
    'passcode pad includes 8, clears on error and never submits incomplete PIN',
    (tester) async {
      final submitted = <String>[];
      await pump(
        tester,
        Scaffold(
          body: SingleChildScrollView(
            child: ProfilePasscode(
              onSubmit: (pin) async {
                submitted.add(pin);
                throw const FormatException('Wrong passcode');
              },
            ),
          ),
        ),
      );
      for (final digit in ['1', '2', '8']) {
        await tester.tap(find.text(digit));
        await tester.pump();
      }
      expect(submitted, isEmpty);
      await tester.tap(find.byIcon(Icons.backspace_rounded));
      await tester.pump();
      await tester.tap(find.text('8'));
      await tester.pump();
      await tester.tap(find.text('4'));
      await tester.pumpAndSettle();
      expect(submitted, ['1284']);
      expect(find.text('Wrong passcode'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'change passcode keeps a moderately spaced keypad on tall screens',
    (tester) async {
      await pump(
        tester,
        const ChangePasscodeScreen(),
        size: const Size(390, 1000),
      );
      final firstSpacing =
          tester.getCenter(find.text('4')).dy -
          tester.getCenter(find.text('1')).dy;
      expect(firstSpacing, inExclusiveRange(75, 95));

      await pump(
        tester,
        const ChangePasscodeScreen(),
        size: const Size(390, 1200),
      );
      final tallerSpacing =
          tester.getCenter(find.text('4')).dy -
          tester.getCenter(find.text('1')).dy;
      expect(tallerSpacing, closeTo(firstSpacing, .1));
      expect(tester.takeException(), isNull);
    },
  );

  for (final size in [const Size(320, 568), const Size(640, 360)]) {
    testWidgets('change passcode remains usable at $size', (tester) async {
      await pump(tester, const ChangePasscodeScreen(), size: size);
      await tester.ensureVisible(find.text('0'));
      await tester.pumpAndSettle();
      expect(tester.getCenter(find.text('0')).dy, lessThan(size.height));
      await tester.tap(find.text('0'));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('sheets are capped and scrollable on a small display', (
    tester,
  ) async {
    await pump(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => profileSheet<void>(
              context,
              Column(children: List.generate(30, (i) => Text('Row $i'))),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
      size: const Size(320, 568),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final sheet = tester.widget<BottomSheet>(find.byType(BottomSheet));
    expect(sheet.constraints!.maxHeight, lessThanOrEqualTo(568));
    expect(find.byType(SingleChildScrollView), findsWidgets);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'appearance choices actually change the theme and persist account settings',
    (tester) async {
      when(
        () => api.patch<dynamic>(any(), data: any(named: 'data')),
      ).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(),
          data: <String, dynamic>{},
        ),
      );
      await pump(tester, const PreferencesScreen(section: 'appearance'));
      when(() => api.get<dynamic>('/profile/preferences')).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(),
          data: {'theme': 'light', 'hideBalances': false},
        ),
      );
      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();
      expect(ProfilePreferences.instance.value['theme'], 'light');
      verify(
        () => api.patch<dynamic>(
          '/profile/preferences',
          data: {'theme': 'light'},
        ),
      ).called(1);
    },
  );
  test('cached preferences are isolated between accounts', () async {
    await ProfilePreferences.instance.update({'hideBalances': true});
    await ProfilePreferences.instance.bind('other');
    expect(ProfilePreferences.instance.value, isEmpty);
    await ProfilePreferences.instance.bind('owner');
    expect(ProfilePreferences.instance.value['hideBalances'], true);
  });

  testWidgets(
    'wallet payment grants the quoted credits and opens the real transaction receipt',
    (tester) async {
      mockImageAssets(tester);
      final pending = <String, dynamic>{
        'id': 'order-one',
        'productId': 'pack-50',
        'kind': 'CREDITS',
        'amount': '6000.00',
        'currency': 'NGN',
        'credits': 50,
        'status': 'PENDING',
        'paymentMethod': 'WALLET',
        'transactionId': null,
        'failureReason': null,
      };
      when(
        () => api.post<dynamic>('/billing/orders', data: any(named: 'data')),
      ).thenAnswer(
        (_) async => Response(requestOptions: RequestOptions(), data: pending),
      );
      when(
        () => api.post<dynamic>(
          '/billing/orders/order-one/confirm',
          data: any(named: 'data'),
        ),
      ).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(),
          data: {
            ...pending,
            'status': 'SUCCESS',
            'transactionId': 'settled-transaction',
          },
        ),
      );
      when(() => api.get<dynamic>('/billing/orders/order-one')).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(),
          data: {
            ...pending,
            'status': 'SUCCESS',
            'transactionId': 'settled-transaction',
          },
        ),
      );
      final router = GoRouter(
        initialLocation: '/purchase',
        routes: [
          GoRoute(
            path: '/purchase',
            builder: (_, _) => const PurchaseScreen(productId: 'pack-50'),
          ),
          GoRoute(
            path: '/app/transactions/:id/receipt',
            builder: (_, state) =>
                Scaffold(body: Text('Receipt ${state.pathParameters['id']}')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ownedFinance(
          MaterialApp.router(theme: BondeTheme.dark(), routerConfig: router),
          id: 'owner',
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Bonde wallet').last);
      await tester.tap(find.text('Bonde wallet').last);
      await tester.pump();
      await tester.ensureVisible(find.text('Pay ₦6,000.00'));
      await tester.tap(find.text('Pay ₦6,000.00'));
      await tester.pumpAndSettle();
      verifyNever(
        () => api.post<dynamic>(
          '/billing/orders/order-one/confirm',
          data: any(named: 'data'),
        ),
      );
      for (final digit in ['1', '2', '3', '4']) {
        await tester.tap(find.text(digit));
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(find.text('50 credits'), findsWidgets);
      expect(find.text('Credit package purchase'), findsOneWidget);
      await tester.ensureVisible(find.text('View Receipt'));
      await tester.tap(find.text('View Receipt'));
      await tester.pumpAndSettle();
      expect(find.text('Receipt settled-transaction'), findsOneWidget);
    },
  );
  testWidgets(
    'annual wallet purchase result preserves the annual billing interval',
    (tester) async {
      mockImageAssets(tester);
      final pending = <String, dynamic>{
        'id': 'order-one',
        'productId': 'premium-annual',
        'kind': 'PREMIUM',
        'amount': '72000.00',
        'currency': 'NGN',
        'credits': 1200,
        'status': 'PENDING',
        'paymentMethod': 'WALLET',
        'transactionId': null,
        'failureReason': null,
      };
      when(
        () => api.post<dynamic>('/billing/orders', data: any(named: 'data')),
      ).thenAnswer(
        (_) async => Response(requestOptions: RequestOptions(), data: pending),
      );
      when(
        () => api.post<dynamic>(
          '/billing/orders/order-one/confirm',
          data: any(named: 'data'),
        ),
      ).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(),
          data: {
            ...pending,
            'status': 'SUCCESS',
            'transactionId': 'settled-transaction',
          },
        ),
      );
      when(() => api.get<dynamic>('/billing/orders/order-one')).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(),
          data: {
            ...pending,
            'status': 'SUCCESS',
            'transactionId': 'settled-transaction',
          },
        ),
      );
      final router = GoRouter(
        initialLocation: '/purchase',
        routes: [
          GoRoute(
            path: '/purchase',
            builder: (_, _) => const PurchaseScreen(
              productId: 'premium-annual',
              consent: true,
            ),
          ),
          GoRoute(
            path: '/app/transactions/:id/receipt',
            builder: (_, state) =>
                Scaffold(body: Text('Receipt ${state.pathParameters['id']}')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ownedFinance(
          MaterialApp.router(theme: BondeTheme.dark(), routerConfig: router),
          id: 'owner',
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Bonde wallet').last);
      await tester.tap(find.text('Bonde wallet').last);
      await tester.pump();
      await tester.ensureVisible(find.text('Pay ₦72,000.00'));
      await tester.tap(find.text('Pay ₦72,000.00'));
      await tester.pumpAndSettle();
      verifyNever(
        () => api.post<dynamic>(
          '/billing/orders/order-one/confirm',
          data: any(named: 'data'),
        ),
      );
      for (final digit in ['1', '2', '3', '4']) {
        await tester.tap(find.text(digit));
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(find.text('Premium subscription · Annual'), findsOneWidget);
      expect(find.text('Premium subscription · Monthly'), findsNothing);
      await tester.ensureVisible(find.text('View Receipt'));
      await tester.tap(find.text('View Receipt'));
      await tester.pumpAndSettle();
      expect(find.text('Receipt settled-transaction'), findsOneWidget);
    },
  );
  testWidgets('profile uses the reference edit icon and verification shield', (
    tester,
  ) async {
    await pump(tester, const ProfileScreen());
    final edit = tester.widget<ProfileTile>(
      find.byWidgetPredicate(
        (w) => w is ProfileTile && w.title == 'Edit profile',
      ),
    );
    expect(edit.iconData, Icons.edit_outlined);
    final verification = tester.widget<ProfileNotice>(
      find.byWidgetPredicate(
        (w) => w is ProfileNotice && w.title == 'Complete your verification',
      ),
    );
    expect(verification.icon, 'security_user');
    expect(
      find.text(
        'Identity verification is incomplete. Finish setup to unlock all wallet features.',
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'settings and notification rows include the reference subtitles',
    (tester) async {
      await pump(tester, const SettingsScreen());
      expect(find.text('Biometrics, passcode and devices'), findsOneWidget);
      expect(find.text('Approvals, spending and renewals'), findsOneWidget);
      await pump(tester, const PreferencesScreen(section: 'notifications'));
      expect(find.text('When your AI agent needs permission'), findsOneWidget);
      expect(
        find.text('Completed, pending and failed payments'),
        findsOneWidget,
      );
      expect(find.text('Approaching your spending limit'), findsOneWidget);
      expect(
        find.text('Upcoming subscriptions and price changes'),
        findsOneWidget,
      );
    },
  );

  testWidgets('edit profile keeps personal values below their labels', (
    tester,
  ) async {
    await pump(tester, const ProfileScreen(edit: true));
    expect(find.text('PERSONAL INFORMATION'), findsOneWidget);
    expect(
      find.byWidgetPredicate((w) => w is ProfileTile && w.personalDetail),
      findsNWidgets(3),
    );
    expect(find.text('Banking identity · BVN verification'), findsOneWidget);
  });
  testWidgets('credit pack action stays visible while the choices scroll', (
    tester,
  ) async {
    await pump(tester, const CreditPacksScreen(), size: const Size(320, 568));
    final action = find.text('Continue');
    final before = tester.getCenter(action);
    expect(action.hitTestable(), findsOneWidget);
    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, -500),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('70 credits'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('70 credits'));
    await tester.pumpAndSettle();
    expect(tester.getCenter(action), before);
    expect(action.hitTestable(), findsOneWidget);
    final button = tester.widget<BondeButton>(
      find.ancestor(of: action, matching: find.byType(BondeButton)),
    );
    expect(button.onPressed, isNotNull);
    expect(tester.takeException(), isNull);
  });
}

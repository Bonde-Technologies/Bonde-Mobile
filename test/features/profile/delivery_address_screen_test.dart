import 'dart:async';

import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/features/profile/presentation/delivery_address_screen.dart';
import 'package:bonde/features/profile/presentation/settings_screens.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/asset_mock.dart';

class _Api extends Mock implements ApiClient {}

const savedAddress = {
  'street': '10 Test Road',
  'addressLine2': 'Flat 2',
  'city': 'London',
  'region': 'London',
  'country': 'United Kingdom',
  'postalCode': '00100',
};

void main() {
  late _Api api;
  setUp(() {
    api = _Api();
    getIt.registerSingleton<ApiClient>(api);
    when(() => api.get<dynamic>('/profile/delivery-address')).thenAnswer(
      (_) async =>
          Response<dynamic>(requestOptions: RequestOptions(), data: null),
    );
    when(
      () => api.put<dynamic>(
        '/profile/delivery-address',
        data: any(named: 'data'),
      ),
    ).thenAnswer(
      (call) async => Response<dynamic>(
        requestOptions: RequestOptions(),
        data: call.namedArguments[#data],
      ),
    );
  });
  tearDown(() async => getIt.reset());

  Future<void> pump(WidgetTester tester, {Widget? home}) async {
    mockImageAssets(tester);
    await tester.pumpWidget(
      MaterialApp(home: home ?? const DeliveryAddressScreen()),
    );
    await tester.pumpAndSettle();
  }

  Finder input(String key) => find.descendant(
    of: find.byKey(ValueKey(key)),
    matching: find.byType(TextField),
  );
  Future<void> save(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  testWidgets('defaults to Nigeria and requires address fields before saving', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text('Nigeria'), findsOneWidget);
    await save(tester, 'Save address');
    expect(find.text('Enter your street address.'), findsOneWidget);
    verifyNever(() => api.put<dynamic>(any(), data: any(named: 'data')));
  });

  testWidgets('loads, updates and reopens a saved international address', (
    tester,
  ) async {
    Map<String, dynamic> stored = {...savedAddress};
    when(() => api.get<dynamic>('/profile/delivery-address')).thenAnswer(
      (_) async =>
          Response<dynamic>(requestOptions: RequestOptions(), data: stored),
    );
    when(
      () => api.put<dynamic>(
        '/profile/delivery-address',
        data: any(named: 'data'),
      ),
    ).thenAnswer((call) async {
      stored = Map<String, dynamic>.from(call.namedArguments[#data] as Map);
      return Response<dynamic>(requestOptions: RequestOptions(), data: stored);
    });
    await pump(tester);
    expect(find.text('United Kingdom'), findsOneWidget);
    await tester.enterText(input('street'), ' 20 New Road ');
    await save(tester, 'Update address');
    expect(stored['street'], '20 New Road');
    expect(stored['postalCode'], '00100');
    await tester.pumpWidget(const SizedBox.shrink());
    await pump(tester);
    expect(find.text('20 New Road'), findsOneWidget);
    expect(find.text('00100'), findsOneWidget);
  });

  testWidgets('keeps entered details after a failed save and retries', (
    tester,
  ) async {
    when(() => api.get<dynamic>('/profile/delivery-address')).thenAnswer(
      (_) async => Response<dynamic>(
        requestOptions: RequestOptions(),
        data: savedAddress,
      ),
    );
    when(
      () => api.put<dynamic>(
        '/profile/delivery-address',
        data: any(named: 'data'),
      ),
    ).thenThrow(const FormatException('Save failed'));
    await pump(tester);
    await tester.enterText(input('street'), '20 Unsaved Road');
    await save(tester, 'Update address');
    expect(find.text('Save failed'), findsOneWidget);
    expect(find.text('20 Unsaved Road'), findsOneWidget);
    when(
      () => api.put<dynamic>(
        '/profile/delivery-address',
        data: any(named: 'data'),
      ),
    ).thenAnswer(
      (call) async => Response<dynamic>(
        requestOptions: RequestOptions(),
        data: call.namedArguments[#data],
      ),
    );
    await save(tester, 'Update address');
    expect(find.text('Delivery address saved.'), findsOneWidget);
  });

  testWidgets('prevents duplicate saves while a request is running', (
    tester,
  ) async {
    final pending = Completer<Response<dynamic>>();
    when(() => api.get<dynamic>('/profile/delivery-address')).thenAnswer(
      (_) async => Response<dynamic>(
        requestOptions: RequestOptions(),
        data: savedAddress,
      ),
    );
    when(
      () => api.put<dynamic>(
        '/profile/delivery-address',
        data: any(named: 'data'),
      ),
    ).thenAnswer((_) => pending.future);
    await pump(tester);
    await tester.ensureVisible(find.text('Update address'));
    await tester.tap(find.text('Update address'));
    await tester.pump();
    await tester.tap(find.text('Update address'));
    verify(
      () => api.put<dynamic>(
        '/profile/delivery-address',
        data: any(named: 'data'),
      ),
    ).called(1);
    pending.complete(
      Response<dynamic>(requestOptions: RequestOptions(), data: savedAddress),
    );
    await tester.pumpAndSettle();
  });

  testWidgets('settings links to the delivery address screen', (tester) async {
    mockImageAssets(tester);
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const SettingsScreen()),
        GoRoute(
          path: '/app/profile/delivery-address',
          builder: (_, _) => const DeliveryAddressScreen(),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delivery address'));
    await tester.pumpAndSettle();
    expect(find.text('Street address'), findsOneWidget);
    expect(find.text('Save address'), findsOneWidget);
  });
}

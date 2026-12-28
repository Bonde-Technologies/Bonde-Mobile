import 'dart:async';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/app_processing.dart';
import 'package:bonde/core/widgets/bonde_processing_overlay.dart';
import 'package:bonde/features/profile/data/nigeria_geo.dart';
import 'package:bonde/features/profile/presentation/saved_addresses_screen.dart';
import 'package:bonde/features/profile/presentation/settings_screens.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import '../../helpers/asset_mock.dart';
import '../../helpers/finance_owner_fixture.dart';

class _Api extends Mock implements ApiClient {}

Map<String, dynamic> savedRow({
  String id = 'a1',
  String street = '12 Example street',
  String lga = 'Ikeja',
  bool isDefault = true,
}) => {
  'id': id,
  'recipientName': 'Abiodun Oseni',
  'recipientPhone': '+234 800 0000 000',
  'street': street,
  'addressLine2': '',
  'city': lga,
  'region': 'Lagos',
  'lga': lga,
  'country': 'Nigeria',
  'postalCode': '',
  'isDefault': isDefault,
};

void main() {
  late _Api api;
  late List<Map<String, dynamic>> stored;

  setUp(() {
    NigeriaGeo.instanceForTesting = NigeriaGeo({
      'Nigeria': {
        'Lagos': ['Ikeja', 'Ikorodu', 'Lagos Island'],
        'Ogun': ['Abeokuta North', 'Sagamu'],
      },
    });
    api = _Api();
    getIt.registerSingleton<ApiClient>(api);
    stored = [];
    when(() => api.get<dynamic>('/profile/preferences')).thenAnswer(
      (_) async => Response<dynamic>(
        requestOptions: RequestOptions(),
        data: <String, dynamic>{},
      ),
    );
    when(() => api.get<dynamic>('/profile/addresses')).thenAnswer(
      (_) async => Response<dynamic>(
        requestOptions: RequestOptions(),
        data: [for (final row in stored) Map<String, dynamic>.from(row)],
      ),
    );
    when(
      () => api.post<dynamic>(
        '/profile/addresses',
        data: any(named: 'data'),
        showProcessing: false,
      ),
    ).thenAnswer((call) async {
      final body = Map<String, dynamic>.from(call.namedArguments[#data] as Map);
      final row = {
        ...savedRow(
          street: body['street'] as String,
          lga: body['lga'] as String,
          isDefault: stored.isEmpty,
        ),
        'id': 'a${stored.length + 1}',
        ...body,
        'isDefault': stored.isEmpty,
      };
      stored.add(row);
      return Response<dynamic>(requestOptions: RequestOptions(), data: row);
    });
    when(
      () => api.patch<dynamic>(
        any(that: startsWith('/profile/addresses/')),
        data: any(named: 'data'),
        showProcessing: false,
      ),
    ).thenAnswer((call) async {
      final id = (call.positionalArguments.first as String).split('/').last;
      final body = Map<String, dynamic>.from(call.namedArguments[#data] as Map);
      final index = stored.indexWhere((e) => e['id'] == id);
      final row = {...stored[index], ...body};
      stored[index] = row;
      return Response<dynamic>(requestOptions: RequestOptions(), data: row);
    });
    when(
      () => api.delete<dynamic>(any(that: startsWith('/profile/addresses/'))),
    ).thenAnswer((call) async {
      final id = (call.positionalArguments.first as String).split('/').last;
      stored.removeWhere((e) => e['id'] == id);
      return Response<dynamic>(
        requestOptions: RequestOptions(),
        data: {'deleted': true, 'id': id},
      );
    });
  });
  tearDown(() async {
    NigeriaGeo.instanceForTesting = null;
    await getIt.reset();
  });

  Future<void> pump(WidgetTester tester, {Widget? home}) async {
    mockImageAssets(tester);
    await tester.pumpWidget(
      ownedFinance(
        MaterialApp(
          builder: (_, child) => BondeProcessingOverlay(child: child!),
          home: home ?? const SavedAddressesScreen(),
        ),
        id: 'owner',
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pick(WidgetTester tester, String key, String option) async {
    await tester.ensureVisible(find.byKey(ValueKey(key)));
    await tester.tap(find.byKey(ValueKey(key)));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(option).last);
    await tester.tap(find.text(option).last);
    await tester.pumpAndSettle();
  }

  Future<void> fillForm(WidgetTester tester) async {
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('recipientName')),
        matching: find.byType(TextField),
      ),
      'Bola Ahmed',
    );
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('recipientPhone')),
        matching: find.byType(TextField),
      ),
      '09034688362',
    );
    await pick(tester, 'region:Nigeria', 'Lagos');
    await pick(tester, 'lga:Nigeria:Lagos', 'Ikorodu');
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('street')),
        matching: find.byType(TextField),
      ),
      '14, Efonalaye Street, Lajo',
    );
  }

  Future<void> submit(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  testWidgets('empty state shows the hero and the add-address card', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text('Saved address'), findsOneWidget);
    expect(
      find.textContaining('BONDE can use these when completing purchase'),
      findsOneWidget,
    );
    expect(find.text('Add new address'), findsOneWidget);
    expect(find.text('Enter a different delivery address'), findsOneWidget);
  });

  testWidgets('lists saved addresses with recipient and phone', (tester) async {
    stored.add(savedRow());
    await pump(tester);
    expect(find.text('12 Example street, Ikeja, Lagos'), findsOneWidget);
    expect(find.text('Abiodun Oseni'), findsOneWidget);
    expect(find.text('+234 800 0000 000'), findsOneWidget);
  });

  testWidgets('defaults to Nigeria and requires fields before saving', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.text('Add new address'));
    await tester.pumpAndSettle();
    expect(find.text('Nigeria'), findsOneWidget);
    await submit(tester, 'Save Address');
    expect(find.text('Enter the recipient’s full name.'), findsOneWidget);
    expect(find.text('Enter a valid phone number.'), findsOneWidget);
    expect(find.text('Enter the street address.'), findsOneWidget);
    expect(find.text('Select the state.'), findsOneWidget);
    verifyNever(
      () => api.post<dynamic>(
        '/profile/addresses',
        data: any(named: 'data'),
        showProcessing: false,
      ),
    );
  });

  testWidgets('cascading state/LGA pickers save a complete address', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.text('Add new address'));
    await tester.pumpAndSettle();
    await fillForm(tester);
    await submit(tester, 'Save Address');
    final created =
        verify(
              () => api.post<dynamic>(
                '/profile/addresses',
                data: captureAny(named: 'data'),
                showProcessing: false,
              ),
            ).captured.single
            as Map<String, dynamic>;
    expect(created['recipientName'], 'Bola Ahmed');
    expect(created['recipientPhone'], '09034688362');
    expect(created['region'], 'Lagos');
    expect(created['lga'], 'Ikorodu');
    // City is derived from the LGA.
    expect(created['city'], 'Ikorodu');
    expect(created['setAsDefault'], false);
    expect(find.text('Address saved.'), findsOneWidget);
    expect(
      find.text('14, Efonalaye Street, Lajo, Ikorodu, Lagos'),
      findsOneWidget,
    );
  });

  testWidgets('saving stays in the form and returns with snackbar feedback', (
    tester,
  ) async {
    final save = Completer<Response<dynamic>>();
    when(
      () => api.post<dynamic>(
        '/profile/addresses',
        data: any(named: 'data'),
        showProcessing: false,
      ),
    ).thenAnswer((_) => save.future);
    await pump(tester);
    await tester.tap(find.text('Add new address'));
    await tester.pumpAndSettle();
    await fillForm(tester);
    await tester.ensureVisible(find.text('Save Address'));
    await tester.tap(find.text('Save Address'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Save Address'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(AppProcessing.instance.isProcessing, isFalse);
    expect(
      find.byKey(const ValueKey('bonde-processing-barrier')),
      findsNothing,
    );
    await tester.tap(find.text('Save Address'));
    verify(
      () => api.post<dynamic>(
        '/profile/addresses',
        data: any(named: 'data'),
        showProcessing: false,
      ),
    ).called(1);
    final row = savedRow();
    stored.add(row);
    save.complete(
      Response<dynamic>(requestOptions: RequestOptions(), data: row),
    );
    await tester.pumpAndSettle();
    expect(find.text('Save Address'), findsNothing);
    expect(find.text('Saved address'), findsOneWidget);
    expect(find.text('12 Example street, Ikeja, Lagos'), findsOneWidget);
    expect(find.widgetWithText(SnackBar, 'Address saved.'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('bonde-processing-barrier')),
      findsNothing,
    );
  });

  testWidgets('the LGA picker stays disabled until a state is selected', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.text('Add new address'));
    await tester.pumpAndSettle();
    expect(find.text('Select state first'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('lga:Nigeria:null')));
    await tester.pumpAndSettle();
    expect(find.text('Ikeja'), findsNothing);
  });

  testWidgets('the menu edits an address through the sheet', (tester) async {
    stored.add(savedRow());
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('menu:a1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(find.text('Edit address'), findsOneWidget);
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('street')),
        matching: find.byType(TextField),
      ),
      '20 New Road',
    );
    await submit(tester, 'Update Address');
    verify(
      () => api.patch<dynamic>(
        '/profile/addresses/a1',
        data: any(named: 'data'),
        showProcessing: false,
      ),
    ).called(1);
    expect(stored.single['street'], '20 New Road');
    expect(find.text('Address updated.'), findsOneWidget);
  });

  testWidgets('the menu deletes an address after confirmation', (tester) async {
    stored.add(savedRow());
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('menu:a1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Remove 12 Example street'), findsOneWidget);
    await tester.tap(find.text('Delete address'));
    await tester.pumpAndSettle();
    verify(() => api.delete<dynamic>('/profile/addresses/a1')).called(1);
    expect(stored, isEmpty);
    expect(find.text('Address deleted.'), findsOneWidget);
  });

  testWidgets('settings links to the saved addresses screen', (tester) async {
    mockImageAssets(tester);
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const SettingsScreen()),
        GoRoute(
          path: AppRoutes.savedAddresses,
          builder: (_, _) => const SavedAddressesScreen(),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ownedFinance(MaterialApp.router(routerConfig: router), id: 'owner'),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Saved addresses'));
    await tester.tap(find.text('Saved addresses'));
    await tester.pumpAndSettle();
    expect(find.text('Saved address'), findsOneWidget);
    expect(find.text('Add new address'), findsOneWidget);
  });
}

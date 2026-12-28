import 'dart:async';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/services/profile_preferences.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'passcode_entry_fakes.dart';

class BillingApi extends Mock implements ApiClient {}

class BillingFixture {
  final api = BillingApi();
  late EntrySession owner;
  int reads = 0, cancels = 0;
  bool failCancel = false;
  String? cancelStatus;
  Completer<void>? cancelGate;
  final summary = <String, dynamic>{
    'plan': 'PREMIUM',
    'billingInterval': 'MONTHLY',
    'billingEmail': 'audit@example.test',
    'periodEnd': '2027-01-27T12:00:00Z',
    'renewalMethod': 'WALLET_AUTOMATIC',
    'cancelAtPeriodEnd': false,
    'activeCardLimit': 10,
    'credits': {
      'total': 80,
      'granted': 100,
      'used': 30,
      'plan': 70,
      'purchased': 10,
      'welcome': 0,
    },
  };
  final catalog = <String, dynamic>{
    'free': {'welcomeCredits': 10},
    'premium': {'id': 'premium-monthly', 'amount': '6000.00', 'credits': 100},
    'annual': {
      'id': 'premium-annual',
      'amount': '72000.00',
      'credits': 1200,
      'monthlyCredits': 100,
    },
    'packs': [
      {'id': 'pack-10', 'amount': '5000.00', 'credits': 10},
      {'id': 'pack-50', 'amount': '6000.00', 'credits': 50},
      {'id': 'pack-60', 'amount': '6500.00', 'credits': 60},
      {'id': 'pack-70', 'amount': '7000.00', 'credits': 70},
    ],
    'methods': {'wallet': true, 'bankTransfer': true, 'card': false},
    'billingEnabled': true,
  };
  final order = <String, dynamic>{
    'id': 'order-1',
    'productId': 'pack-50',
    'productName': '50 AI credits',
    'kind': 'CREDITS',
    'status': 'PENDING',
    'amount': '6000.00',
    'credits': 50,
    'paymentMethod': 'WALLET',
    'createdAt': '2026-12-27T12:00:00Z',
  };
  Response<dynamic> response(Object? value) =>
      Response<dynamic>(requestOptions: RequestOptions(), data: value);
  Future<void> setup() async {
    SharedPreferences.setMockInitialValues({});
    await ProfilePreferences.instance.bind(null);
    await ProfilePreferences.instance.bind('audit-owner');
    owner = EntrySession(unlocked: true, id: 'audit-owner');
    getIt.registerSingleton<ApiClient>(api);
    when(() => api.get<dynamic>(any())).thenAnswer((call) async {
      final path = call.positionalArguments.first as String;
      if (path == '/billing/summary') {
        reads++;
        return response({...summary});
      }
      if (path == '/billing/catalog') return response({...catalog});
      if (path == '/billing/history') {
        return response([
          {...order},
        ]);
      }
      if (path == '/billing/orders/order-1') return response({...order});
      return response(<String, dynamic>{});
    });
    when(() => api.post<dynamic>(any(), data: any(named: 'data'))).thenAnswer((
      call,
    ) async {
      final path = call.positionalArguments.first as String;
      if (path.endsWith('/cancel') || path == '/billing/cancel-subscription') {
        cancels++;
        await cancelGate?.future;
        if (failCancel) throw StateError('Synthetic uncertain cancellation');
        if (path == '/billing/cancel-subscription') {
          summary['cancelAtPeriodEnd'] = true;
          return response({...summary});
        }
        order['status'] = cancelStatus ?? 'CANCELLED';
        return response({...order});
      }
      if (path.endsWith('/reconcile')) return response({...order});
      throw StateError('Unexpected command: $path');
    });
  }

  Future<void> rememberOrder() =>
      ProfilePreferences.instance.local('purchase.pack-50', {
        'key': 'synthetic-stable-identity',
        'id': 'order-1',
        'method': order['paymentMethod'],
      });
  Future<void> mount(
    WidgetTester t,
    Widget screen, {
    Size size = const Size(390, 844),
    bool settle = true,
    GlobalKey? rootKey,
    ThemeData? theme,
  }) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = size;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      RepaintBoundary(
        key: rootKey,
        child: BlocProvider<SessionCubit>.value(
          value: owner.cubit,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: theme ?? BondeTheme.dark(),
            home: screen,
          ),
        ),
      ),
    );
    if (settle) await t.pumpAndSettle();
  }

  Future<void> dispose() async {
    await owner.close();
    await getIt.reset();
    await ProfilePreferences.instance.bind(null);
  }
}

Future<void> billingReveal(WidgetTester t, String label) async {
  await t.ensureVisible(find.text(label).last);
  await t.pumpAndSettle();
}

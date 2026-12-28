import 'dart:io';
import 'dart:ui' as ui;
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/services/profile_preferences.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_app_text_scaling.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/transactions/data/transaction_record.dart';
import 'package:bonde/features/transactions/data/transactions_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../../../test/helpers/passcode_entry_fakes.dart';
import '../../21-ai-complete/harness/capture_before_test.dart' as matrix;

class Api extends Mock implements ApiClient {}

class Repo extends Mock implements TransactionsRepository {}

void captures(
  String phase,
  Widget Function() about,
  Widget Function(TransactionsRepository, String) receipt,
) {
  WidgetController.hitTestWarningShouldBeFatal = true;
  setUpAll(() => registerFallbackValue(CancelToken()));
  for (final cfg in matrix.configs) {
    group(cfg.name, () {
      late EntrySession owner;
      late Repo repo;
      setUp(() async {
        SharedPreferences.setMockInitialValues({});
        await ProfilePreferences.instance.bind(null);
        await ProfilePreferences.instance.bind('wordmark-owner');
        owner = EntrySession(id: 'wordmark-owner', unlocked: true);
        repo = Repo();
        final api = Api();
        getIt.registerSingleton<ApiClient>(api);
        getIt.registerSingleton<UiFeedbackService>(UiFeedbackService());
        when(
          () => api.get<dynamic>(any(), cancelToken: any(named: 'cancelToken')),
        ).thenAnswer(
          (i) async => Response<dynamic>(
            requestOptions: RequestOptions(
              path: i.positionalArguments[0] as String,
            ),
            data: {
              'legal': {
                'terms': 'https://www.usebonde.com/terms',
                'privacy': 'https://www.usebonde.com/privacy',
                'refund': 'https://www.usebonde.com/contact',
              },
            },
          ),
        );
        PackageInfo.setMockInitialValues(
          appName: 'Bonde',
          packageName: 'com.bonde',
          version: '1.0.0',
          buildNumber: '1',
          buildSignature: 'synthetic',
        );
        when(() => repo.get('receipt-example')).thenAnswer(
          (_) async => TransactionRecord.fromJson({
            'id': 'receipt-example',
            'type': 'PAYMENT',
            'status': 'SUCCESS',
            'approvalStatus': 'APPROVED',
            'amount': '125.00',
            'currency': 'NGN',
            'createdAt': '2026-12-27T11:00:00Z',
            'description': 'Example purchase',
            'metadata': {
              'transactionType': 'ONE_TIME_PURCHASE',
              'merchant': 'Example merchant',
              'item': 'Example item',
            },
          }),
        );
      });
      tearDown(() async {
        await owner.close();
        await getIt.reset();
        await ProfilePreferences.instance.bind(null);
      });
      for (final scene in ['about', 'receipt']) {
        testWidgets('$phase $scene', (t) async {
          await matrix.setupCapture(t, cfg);
          final key = GlobalKey();
          final nav = GlobalKey<NavigatorState>();
          await t.pumpWidget(
            RepaintBoundary(
              key: key,
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                navigatorKey: nav,
                scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
                theme: BondeTheme.dark(),
                builder: (_, child) => BlocProvider<SessionCubit>.value(
                  value: owner.cubit,
                  child: BondeAppTextScaling(child: child!),
                ),
                home: const Scaffold(),
              ),
            ),
          );
          await t.pumpAndSettle();
          nav.currentState!.push<void>(
            MaterialPageRoute(
              builder: (_) =>
                  scene == 'about' ? about() : receipt(repo, 'receipt-example'),
            ),
          );
          await t.pumpAndSettle();
          await snap(t, key, phase, cfg.name + '-' + scene);
          final scroll = find.byType(SingleChildScrollView);
          if (scroll.evaluate().isNotEmpty) {
            await t.drag(scroll.last, const Offset(0, -1400));
            await t.pumpAndSettle();
          }
          await snap(t, key, phase, cfg.name + '-' + scene + '-lower');
        });
      }
    });
  }
}

Future<void> snap(
  WidgetTester t,
  GlobalKey key,
  String phase,
  String scene,
) async {
  await t.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 65)),
  );
  await t.pumpAndSettle();
  await t.runAsync(() async {
    final image =
        await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary)
            .toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File(
      'docs/ui-audit/mobile/segments/31-exact-brand-wordmark/$phase/$scene.png',
    ).writeAsBytesSync(bytes!.buffer.asUint8List());
    image.dispose();
  });
  expect(t.takeException(), isNull);
}

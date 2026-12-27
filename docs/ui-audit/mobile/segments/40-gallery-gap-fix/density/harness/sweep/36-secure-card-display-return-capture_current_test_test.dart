import '../../../../39-consolidated-final-mobile-fix/harness/sweep/capture_fonts.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:bonde/core/config/app_config.dart';
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/network/paginated_response.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/cards/data/card_models.dart';
import 'package:bonde/features/cards/data/card_access.dart';
import 'package:bonde/features/cards/data/cards_repository.dart';
import 'package:bonde/features/cards/presentation/card_details_screen.dart';
import 'package:bonde/features/finance/finance_repository.dart';
import 'package:bonde/features/finance/secure_card_screen.dart' as secure;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';
import '../../../../../../../../test/features/finance/secure_card_screen_test.dart'
    as f;
import '../../../../../../../../test/features/cards/cards_samples.dart';
import '../../../../../../../../test/helpers/passcode_entry_fakes.dart';
import '../../../../../../../../test/helpers/finance_confirmation.dart';
import '../../../../32-standalone-frame-reconciliation/harness/captures_test.dart'
    as c;

class Repo extends Mock implements CardsRepository {}

class Finance extends Mock implements FinanceRepository {}

class Log extends Mock implements LoggingService {}

const phase = String.fromEnvironment('PHASE', defaultValue: 'after');
const out =
    'docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/36-secure-card-display-return/$phase';
Future<void> snap(WidgetTester t, GlobalKey key, String name) async {
  await t.runAsync(() async {
    await Future<void>.delayed(const Duration(milliseconds: 35));
  });
  await t.pump();
  await t.runAsync(() async {
    final im =
        await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary)
            .toImage(pixelRatio: 1);
    final data = await im.toByteData(format: ui.ImageByteFormat.png);
    File('$out/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    im.dispose();
  });
  expect(t.takeException(), isNull);
}

void main() { setUpAll(loadFallbackFont);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/36-secure-card-display-return/after').createSync(recursive:true);
  WidgetController.hitTestWarningShouldBeFatal = true;
  for (final cfg in c.configs) {
    for (final scene in [
      'loading',
      'ready',
      'main-error',
      'subframe-error',
      'timeout',
      'invalid',
      'hidden',
      'return',
    ]) {
      testWidgets('${cfg.name} $scene', (t) async {
        final session = EntrySession(unlocked: true, id: 'owner');
        final platform = f.TestWebViewPlatform()
          ..label = 'SYNTHETIC PROVIDER VIEW\nNo real card data';
        platform.autoFinish = scene != 'loading' && scene != 'timeout';
        WebViewPlatform.instance = platform;
        addTearDown(() async {
          if (platform.creations > 0 &&
              !platform.controller.cleared.isCompleted)
            platform.controller.cleared.complete();
          await t.pumpWidget(const SizedBox());
          await t.pump();
          await session.close();
          await getIt.reset();
        });
        await c.setupCapture(t, cfg);
        registerFinanceConfirmation();
        Widget page = secure.SecureCardScreen(
          session: scene == 'invalid'
              ? {'token': null, 'cardId': 'fixture'}
              : {'token': 'synthetic', 'cardId': 'provider-fixture'},
          production: false,
          baseUrl: 'https://api.example.test',
        );
        if (scene == 'return') {
          final repo = Repo(), finance = Finance(), log = Log();
          getIt.registerSingleton<CardsRepository>(repo);
          getIt.registerSingleton<LoggingService>(log);
          getIt.registerSingleton<UiFeedbackService>(UiFeedbackService());
          getIt.registerSingleton<AppConfig>(
            const AppConfig(
              apiBaseUrl: 'https://api.example.test/api',
              supabaseUrl: '',
              socketUrl: '',
              flavor: AppFlavor.dev,
              appName: 'Bonde',
            ),
          );
          when(() => log.error(any(), any(), any())).thenReturn(null);
          when(() => repo.finance).thenReturn(finance);
          when(finance.overview).thenAnswer(
            (_) async => {
              'capabilities': {'environment': 'sandbox'},
            },
          );
          when(
            () => finance.post('cards/card_1/display-session', {
              'passcode': '1234',
            }),
          ).thenAnswer(
            (_) async => {'token': 'synthetic', 'cardId': 'provider-fixture'},
          );
          when(() => repo.get('card_1')).thenAnswer(
            (_) async => sampleCard(externalReferenceId: 'provider-fixture'),
          );
          when(
            () => repo.availability('card_1'),
          ).thenAnswer((_) async => const CardAvailability('NONE'));
          when(() => repo.locks('card_1')).thenAnswer((_) async => []);
          when(() => repo.merchants('card_1')).thenAnswer((_) async => []);
          when(() => repo.categories('card_1')).thenAnswer((_) async => []);
          when(() => repo.history('card_1')).thenAnswer((_) async => []);
          when(() => repo.transactions('card_1')).thenAnswer(
            (_) async => const PaginatedResponse<CardTransaction>(
              items: [],
              total: 0,
              page: 1,
              pageSize: 20,
              totalPages: 0,
            ),
          );
          page = const CardDetailsScreen(cardId: 'card_1');
        }
        final key = GlobalKey();
        await t.pumpWidget(
          RepaintBoundary(
            key: key,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
              theme: BondeTheme.dark().copyWith(
                filledButtonTheme: FilledButtonThemeData(
                  style: BondeTheme.dark().filledButtonTheme.style?.copyWith(
                    textStyle: const WidgetStatePropertyAll(
                      TextStyle(
                        fontFamily: 'Roboto',
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
              builder: (_, child) => BlocProvider<SessionCubit>.value(
                value: session.cubit,
                child: child!,
              ),
              home: page,
            ),
          ),
        );
        if (scene == 'loading' || scene == 'timeout') {
          await t.pump(const Duration(milliseconds: 200));
        } else {
          await t.pumpAndSettle();
        }
        if (scene == 'main-error' || scene == 'subframe-error') {
          platform.navigation.resourceError!(
            WebResourceError(
              errorCode: -1,
              description: 'synthetic provider failure',
              isForMainFrame: scene == 'main-error',
            ),
          );
          await t.pump();
          if (!platform.controller.cleared.isCompleted)
            platform.controller.cleared.complete();
          await t.pumpAndSettle();
        }
        if (scene == 'timeout') {
          await t.pump(const Duration(seconds: 21));
          platform.controller.cleared.complete();
          await t.pumpAndSettle();
        }
        if (scene == 'hidden') {
          await t.pump(const Duration(seconds: 90));
          platform.controller.cleared.complete();
          await t.pumpAndSettle();
        }
        if (scene == 'return') {
          final reveal = find.byTooltip('Reveal card details');
          await t.scrollUntilVisible(
            reveal,
            150,
            scrollable: find.byType(Scrollable).first,
          );
          await t.ensureVisible(reveal);
          await t.pumpAndSettle();
          await t.tap(reveal);
          await t.pumpAndSettle();
          for (final digit in ['1', '2', '3', '4']) {
            final key = find.byKey(ValueKey('passcode-entry-key-$digit'));
            await t.ensureVisible(key);
            await t.pumpAndSettle();
            expect(key.hitTestable(), findsOneWidget);
            await t.tap(key);
            await t.pump();
          }
          await t.pump(const Duration(milliseconds: 800));
          await t.pumpAndSettle();
          expect(find.byType(secure.SecureCardScreen), findsOneWidget);
          await t.tap(find.byTooltip('Back'));
          await t.pump();
          platform.controller.cleared.complete();
          await t.pumpAndSettle();
          expect(find.byType(secure.SecureCardScreen), findsNothing);
        }
        await snap(t, key, '${cfg.name}-$scene-top');
        if (scene == 'loading') {
          return;
        }
        final list = find.byType(ListView);
        final single = find.byType(SingleChildScrollView);
        if (list.evaluate().isNotEmpty || single.evaluate().isNotEmpty) {
          final scroll = list.evaluate().isNotEmpty ? list.first : single.first;
          for (var n = 0; n < 3; n++) {
            await t.drag(scroll, const Offset(0, -2000));
            await t.pumpAndSettle();
          }
        }
        if (phase == 'after' && !['hidden', 'return'].contains(scene)) {
          final action = find.widgetWithText(
            FilledButton,
            'Back to Card Details',
          );
          await t.ensureVisible(action);
          await t.pumpAndSettle();
          expect(action.hitTestable(), findsOneWidget);
        }
        await snap(t, key, '${cfg.name}-$scene-lower');
      });
    }
  }
}

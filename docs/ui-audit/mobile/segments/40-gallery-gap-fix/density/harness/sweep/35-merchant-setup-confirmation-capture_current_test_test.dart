import '../../../../39-consolidated-final-mobile-fix/harness/sweep/capture_fonts.dart';
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/cards/data/cards_repository.dart';
import 'package:bonde/features/cards/data/card_models.dart';
import 'package:bonde/features/cards/presentation/merchant_setup_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import '../../../../../../../../test/features/cards/merchant_setup_screen_test.dart'
    as f;
import '../../../../../../../../test/helpers/passcode_entry_fakes.dart';
import '../../../../32-standalone-frame-reconciliation/harness/captures_test.dart'
    as c;

const phase = String.fromEnvironment('PHASE', defaultValue: 'after');
const out =
    'docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/35-merchant-setup-confirmation/$phase';
Future<void> snap(WidgetTester t, GlobalKey key, String name) async {
  await t.runAsync(() async {
    await Future<void>.delayed(const Duration(milliseconds: 35));
  });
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

void main() { setUpAll(loadFallbackFont);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/35-merchant-setup-confirmation/after').createSync(recursive:true);
  WidgetController.hitTestWarningShouldBeFatal = true;
  for (final cfg in c.configs) {
    for (final scene in [
      'start',
      'validation',
      'waiting',
      'review',
      'expired',
      'confirmed',
      'error',
      'blocked',
      'unknown',
      'loading',
    ]) {
      testWidgets('${cfg.name} $scene', (t) async {
        final repo = f.MerchantRepo(),
            session = EntrySession(unlocked: true, id: 'owner');
        getIt.registerSingleton<CardsRepository>(repo);
        addTearDown(() async {
          await session.close();
          await getIt.reset();
        });
        final card = scene == 'blocked'
            ? f.merchantCard().copyWith(status: CardStatus.cancelled)
            : f.merchantCard();
        when(() => repo.get(any())).thenAnswer((_) async => card);
        when(() => repo.enrollment(any())).thenAnswer(
          (_) async => f.merchantEvidence(
            status: switch (scene) {
              'start' => 'NONE',
              'validation' => 'NONE',
              'confirmed' => 'BOUND',
              'expired' => 'EXPIRED',
              'unknown' => 'UNKNOWN',
              _ => 'PENDING',
            },
            candidates: !['start', 'validation', 'waiting'].contains(scene),
            expiry: DateTime.utc(
              scene == 'expired' ? 2020 : 2030,
              1,
              1,
              10,
              10,
            ),
          ),
        );
        if (scene == 'error')
          when(() => repo.enrollment(any())).thenThrow(StateError('offline'));
        final gate = Completer<Map<String, dynamic>>();
        if (scene == 'loading')
          when(() => repo.enrollment(any())).thenAnswer((_) => gate.future);
        await c.setupCapture(t, cfg);
        final key = GlobalKey();
        await t.pumpWidget(
          RepaintBoundary(
            key: key,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              // Native Android uses Roboto for unspecified Material button fonts.
              // Supply that default explicitly in both phases, because the
              // widget-test engine otherwise substitutes square Ahem glyphs.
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
                outlinedButtonTheme: OutlinedButtonThemeData(
                  style: BondeTheme.dark().outlinedButtonTheme.style?.copyWith(
                    textStyle: const WidgetStatePropertyAll(
                      TextStyle(fontFamily: 'Roboto'),
                    ),
                  ),
                ),
              ),
              builder: (_, child) => BlocProvider<SessionCubit>.value(
                value: session.cubit,
                child: child!,
              ),
              home: MerchantSetupScreen(card: card),
            ),
          ),
        );
        if (scene == 'loading') {
          await t.pump(const Duration(milliseconds: 200));
          if (scene == 'validation') {
            final action = find.widgetWithText(
              FilledButton,
              'Start setup with passcode',
            );
            await t.scrollUntilVisible(
              action,
              150,
              scrollable: find.byType(Scrollable).first,
            );
            await t.ensureVisible(action);
            await t.pumpAndSettle();
            for (
              var n = 0;
              n < 20 && action.hitTestable().evaluate().isEmpty;
              n++
            ) {
              await t.drag(find.byType(ListView).first, const Offset(0, -150));
              await t.pumpAndSettle();
            }
            expect(action.hitTestable(), findsOneWidget);
            await t.tap(action);
            await t.pumpAndSettle();
          }
          await snap(t, key, '${cfg.name}-$scene-top');
          await t.pumpWidget(const SizedBox());
          gate.complete(f.merchantEvidence());
          await t.pump();
          return;
        }
        await t.pumpAndSettle();
        if (scene == 'validation') {
          final action = find.widgetWithText(
            FilledButton,
            'Start setup with passcode',
          );
          await t.scrollUntilVisible(
            action,
            150,
            scrollable: find.byType(Scrollable).first,
          );
          await t.ensureVisible(action);
          await t.pumpAndSettle();
          for (
            var n = 0;
            n < 20 && action.hitTestable().evaluate().isEmpty;
            n++
          ) {
            await t.drag(find.byType(ListView).first, const Offset(0, -150));
            await t.pumpAndSettle();
          }
          expect(action.hitTestable(), findsOneWidget);
          await t.tap(action);
          await t.pumpAndSettle();
        }
        await snap(t, key, '${cfg.name}-$scene-top');
        if (scene == 'review') {
          final check = find.byType(CheckboxListTile);
          if (phase == 'after')
            await t.scrollUntilVisible(
              check,
              150,
              scrollable: find.byType(Scrollable).first,
            );
          if (check.evaluate().isNotEmpty) {
            await t.ensureVisible(check);
            await t.pumpAndSettle();
            await t.tap(check);
            await t.pumpAndSettle();
            final button = find.widgetWithText(
              FilledButton,
              'Confirm merchant with passcode',
            );
            await t.ensureVisible(button);
            await t.pumpAndSettle();
            expect(button.hitTestable(), findsOneWidget);
            if (cfg.name == '390') {
              await Scrollable.ensureVisible(
                t.element(find.text('Example Store Retail')),
                alignment: 0.05,
              );
              await t.pumpAndSettle();
              expect(button.hitTestable(), findsOneWidget);
            }
            await snap(t, key, '${cfg.name}-$scene-confirm');
          }
        }
        final field = find.byType(TextField);
        if (scene == 'start' && field.evaluate().isNotEmpty) {
          await t.ensureVisible(field);
          await t.enterText(field, 'Example Store');
          await t.pumpAndSettle();
        }
        for (var n = 0; n < 3; n++) {
          await t.drag(find.byType(ListView).first, const Offset(0, -2000));
          await t.pumpAndSettle();
        }
        if (phase == 'after' && scene == 'start') {
          final button = find.widgetWithText(
            FilledButton,
            'Start setup with passcode',
          );
          await t.ensureVisible(button);
          await t.pumpAndSettle();
          expect(button.hitTestable(), findsOneWidget);
        }
        await snap(t, key, '${cfg.name}-$scene-lower');
      });
    }
  }
}

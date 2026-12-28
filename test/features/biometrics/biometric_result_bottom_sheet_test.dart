import 'dart:async';
import 'dart:io';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/biometrics/presentation/widgets/biometric_result_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _Harness {
  final nav = GlobalKey<NavigatorState>();
  int callbacks = 0;
  BiometricSheetResult? result;
  bool completed = false;
  late BuildContext owner;
}

void main() {
  Future<_Harness> pumpSheet(
    WidgetTester t, {
    required bool success,
    Size size = const Size(390, 844),
    double scale = 1,
    double side = 0,
    double keyboard = 0,
  }) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    t.view.padding = FakeViewPadding(
      top: 47,
      bottom: 34,
      left: side,
      right: side,
    );
    t.view.viewInsets = FakeViewPadding(bottom: keyboard);
    addTearDown(t.view.reset);
    final bytes = File('assets/fonts/Geist-Variable.ttf').readAsBytesSync();
    await (FontLoader(
      'Geist',
    )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    final h = _Harness();
    await t.pumpWidget(
      MaterialApp(
        navigatorKey: h.nav,
        theme: BondeTheme.dark(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: const Scaffold(body: Text('BASE')),
      ),
    );
    unawaited(
      h.nav.currentState!.push(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: 'owner'),
          builder: (_) => Scaffold(
            body: Builder(
              builder: (context) {
                h.owner = context;
                return Center(
                  child: TextButton(
                    onPressed: () async {
                      h.result = await BiometricResultBottomSheet.show(
                        context,
                        isSuccess: success,
                        onPrimaryAction: () => h.callbacks++,
                      );
                      h.completed = true;
                    },
                    child: const Text('OPEN'),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('OPEN'));
    await t.pumpAndSettle();
    return h;
  }

  Finder primary() => find.byKey(const ValueKey('biometric-result-primary'));
  Finder close() => find.widgetWithIcon(IconButton, Icons.close);
  for (final success in [true, false]) {
    final kind = success ? 'success' : 'failure';
    testWidgets('$kind reference geometry, colors and typography', (t) async {
      await pumpSheet(t, success: success);
      expect(
        find.text(success ? 'Biometrics Enabled' : 'Biometrics Failed'),
        findsOneWidget,
      );
      expect(
        find.text('Biometrics active for secure transactions'),
        success ? findsOneWidget : findsNothing,
      );
      expect(
        t.getSize(find.byKey(const ValueKey('biometric-result-badge'))),
        const Size(84.96, 84.96),
      );
      expect(
        t.getSize(find.byKey(const ValueKey('biometric-result-core'))),
        const Size(51.92, 51.92),
      );
      final core = t.widget<Container>(
        find.byKey(const ValueKey('biometric-result-core')),
      );
      expect(
        (core.decoration! as BoxDecoration).color,
        success ? const Color(0xFFFF4B00) : const Color(0xFFCF142B),
      );
      final surface = t.widget<DecoratedBox>(
        find.byKey(const ValueKey('biometric-result-surface')),
      );
      final d = surface.decoration as BoxDecoration;
      expect(d.color, const Color(0xFF1B1B1D));
      expect(
        d.borderRadius,
        const BorderRadius.vertical(top: Radius.circular(32)),
      );
      expect(
        t
            .getRect(find.byKey(const ValueKey('biometric-result-surface')))
            .height,
        closeTo(success ? 491.96 : 425.96, 3),
      );
      expect(
        t
            .widget<Text>(
              find.text(success ? 'Biometrics Enabled' : 'Biometrics Failed'),
            )
            .style!
            .fontSize,
        28,
      );
      expect(t.getSize(primary()).height, 56);
      expect(
        t.widget<FilledButton>(primary()).style!.backgroundColor!.resolve({}),
        const Color(0xFFFF4B00),
      );
      final barrier = t.widget<ModalBarrier>(find.byType(ModalBarrier).last);
      expect(barrier.color!.a, lessThan(1.0));
    });
    testWidgets(
      '$kind primary settles once after animation and retains the owner route',
      (t) async {
        final h = await pumpSheet(t, success: success);
        final action = t.widget<FilledButton>(primary()).onPressed!;
        final dismiss = t.widget<IconButton>(close()).onPressed!;
        action();
        action();
        dismiss();
        expect(h.callbacks, 0);
        expect(h.completed, isFalse);
        await t.pump(const Duration(milliseconds: 40));
        expect(h.callbacks, 0);
        await t.pumpAndSettle();
        expect(h.callbacks, 1);
        expect(h.result, BiometricSheetResult.primary);
        expect(h.completed, isTrue);
        expect(find.text('OPEN'), findsOneWidget);
        expect(find.text('BASE'), findsNothing);
        action();
        dismiss();
        await t.pump();
        expect(h.callbacks, 1);
        expect(find.text('OPEN'), findsOneWidget);
      },
    );
    testWidgets('$kind close wins over a stale primary callback', (t) async {
      final h = await pumpSheet(t, success: success);
      final action = t.widget<FilledButton>(primary()).onPressed!;
      final dismiss = t.widget<IconButton>(close()).onPressed!;
      dismiss();
      action();
      dismiss();
      await t.pumpAndSettle();
      expect(h.callbacks, 0);
      expect(h.result, BiometricSheetResult.dismissed);
      expect(find.text('OPEN'), findsOneWidget);
    });
    testWidgets('$kind system Back dismisses without invoking primary', (
      t,
    ) async {
      final h = await pumpSheet(t, success: success);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(h.result, BiometricSheetResult.dismissed);
      expect(h.callbacks, 0);
      expect(find.text('OPEN'), findsOneWidget);
    });
    testWidgets('$kind barrier dismisses without invoking primary', (t) async {
      final h = await pumpSheet(t, success: success);
      await t.tapAt(const Offset(195, 80));
      await t.pumpAndSettle();
      expect(h.result, BiometricSheetResult.dismissed);
      expect(h.callbacks, 0);
      expect(find.text('OPEN'), findsOneWidget);
    });
    testWidgets('$kind drag dismisses without invoking primary', (t) async {
      final h = await pumpSheet(t, success: success);
      await t.drag(
        find.byKey(const ValueKey('biometric-result-badge')),
        const Offset(0, 650),
      );
      await t.pumpAndSettle();
      expect(h.result, BiometricSheetResult.dismissed);
      expect(h.callbacks, 0);
      expect(find.text('OPEN'), findsOneWidget);
    });
    testWidgets('$kind stale primary cannot pop a covering route', (t) async {
      final h = await pumpSheet(t, success: success);
      final action = t.widget<FilledButton>(primary()).onPressed!;
      unawaited(
        h.nav.currentState!.push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('COVER')),
          ),
        ),
      );
      await t.pumpAndSettle();
      action();
      await t.pump();
      expect(find.text('COVER'), findsOneWidget);
      expect(h.callbacks, 0);
      h.nav.currentState!.pop();
      await t.pumpAndSettle();
      await t.tap(primary());
      await t.pumpAndSettle();
      expect(h.callbacks, 1);
      expect(find.text('OPEN'), findsOneWidget);
    });
    testWidgets(
      '$kind owner disposal during dismissal suppresses primary callback',
      (t) async {
        final h = await pumpSheet(t, success: success);
        t.widget<FilledButton>(primary()).onPressed!();
        unawaited(
          h.nav.currentState!.pushAndRemoveUntil(
            MaterialPageRoute<void>(
              builder: (_) => const Scaffold(body: Text('REPLACEMENT')),
            ),
            (_) => false,
          ),
        );
        await t.pumpAndSettle();
        expect(h.callbacks, 0);
        expect(find.text('REPLACEMENT'), findsOneWidget);
        expect(t.takeException(), isNull);
      },
    );
    testWidgets('$kind close is an accessible44px keyboard action', (t) async {
      final h = await pumpSheet(t, success: success);
      expect(t.getSize(close()), const Size(44, 44));
      expect(find.byTooltip('Close result'), findsOneWidget);
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(h.result, BiometricSheetResult.dismissed);
      expect(h.callbacks, 0);
    });
    for (final config in [
      (const Size(320, 568), 2.0, 0.0, 0.0),
      (const Size(844, 390), 2.0, 44.0, 0.0),
      (const Size(600, 960), 1.5, 0.0, 0.0),
      (const Size(320, 568), 2.0, 0.0, 240.0),
    ]) {
      testWidgets(
        '$kind actions remain reachable ${config.$1} text${config.$2} keyboard${config.$4}',
        (t) async {
          final h = await pumpSheet(
            t,
            success: success,
            size: config.$1,
            scale: config.$2,
            side: config.$3,
            keyboard: config.$4,
          );
          final bounds = t.getRect(
            find.byKey(const ValueKey('biometric-result-surface')),
          );
          expect(bounds.left, greaterThanOrEqualTo(config.$3));
          expect(bounds.right, lessThanOrEqualTo(config.$1.width - config.$3));
          final closeBefore = t.getRect(close());
          await t.ensureVisible(primary());
          await t.pumpAndSettle();
          expect(t.getRect(close()), closeBefore);
          expect(t.getSize(primary()).height, greaterThanOrEqualTo(56));
          expect(
            t.getRect(primary()).bottom,
            lessThanOrEqualTo(config.$1.height - config.$4),
          );
          await t.tap(primary());
          await t.pumpAndSettle();
          expect(h.callbacks, 1);
          expect(h.result, BiometricSheetResult.primary);
          expect(t.takeException(), isNull);
        },
      );
    }
  }
}

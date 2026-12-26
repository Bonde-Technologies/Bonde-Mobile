import 'dart:async';
import 'package:bonde/features/passcode/presentation/widgets/passcode_success_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<(GlobalKey<NavigatorState>, List<PasscodeSheetResult?>)> open(
    WidgetTester t,
  ) async {
    final nav = GlobalKey<NavigatorState>();
    final results = <PasscodeSheetResult?>[];
    await t.pumpWidget(
      MaterialApp(
        navigatorKey: nav,
        home: const Scaffold(body: Text('ROOT')),
      ),
    );
    unawaited(
      nav.currentState!.push(
        MaterialPageRoute<void>(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                results.add(await PasscodeSuccessSheet.show(context));
              },
              child: const Text('Show receipt'),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Show receipt'));
    await t.pumpAndSettle();
    return (nav, results);
  }

  for (final exit in ['Continue', 'Close', 'barrier', 'Back', 'drag']) {
    testWidgets(
      '$exit settles only after reverse animation and keeps presenter',
      (t) async {
        final (_, results) = await open(t);
        switch (exit) {
          case 'Continue':
            await t.tap(find.text('Continue'));
          case 'Close':
            await t.tap(find.byKey(const ValueKey('passcode-sheet-close')));
          case 'barrier':
            await t.tapAt(const Offset(400, 10));
          case 'Back':
            await t.binding.handlePopRoute();
          case 'drag':
            await t.drag(
              find.byKey(const ValueKey('passcode-success-surface')),
              const Offset(0, 600),
            );
        }
        await t.pump();
        if (exit != 'drag') expect(results, isEmpty);
        await t.pumpAndSettle();
        expect(results, hasLength(1));
        expect(
          results.single,
          exit == 'Continue'
              ? PasscodeSheetResult.continuePressed
              : PasscodeSheetResult.dismissed,
        );
        expect(find.text('Show receipt'), findsOneWidget);
      },
    );
  }
  testWidgets('rapid mixed and stale actions cannot pop presenter or cover', (
    t,
  ) async {
    final (nav, results) = await open(t);
    final primary = t
        .widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue'))
        .onPressed!;
    final close = t
        .widget<IconButton>(find.byKey(const ValueKey('passcode-sheet-close')))
        .onPressed!;
    primary();
    close();
    primary();
    await t.pumpAndSettle();
    expect(results, hasLength(1));
    expect(find.text('Show receipt'), findsOneWidget);
    primary();
    close();
    await t.pump();
    expect(find.text('Show receipt'), findsOneWidget);
    unawaited(
      nav.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('COVER')),
        ),
      ),
    );
    await t.pumpAndSettle();
    primary();
    close();
    await t.pumpAndSettle();
    expect(find.text('COVER'), findsOneWidget);
  });
  testWidgets(
    'covered receipt rejects stale action and abandons handoff after return',
    (t) async {
      final (nav, results) = await open(t);
      final primary = t
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue'))
          .onPressed!;
      unawaited(
        nav.currentState!.push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('COVER')),
          ),
        ),
      );
      await t.pumpAndSettle();
      primary();
      await t.pump();
      expect(find.text('COVER'), findsOneWidget);
      expect(results, isEmpty);
      nav.currentState!.pop();
      await t.pumpAndSettle();
      await t.tap(find.text('Continue'));
      await t.pumpAndSettle();
      expect(results, [null]);
    },
  );
  testWidgets('background during reverse animation discards handoff', (
    t,
  ) async {
    final (_, results) = await open(t);
    await t.tap(find.text('Continue'));
    await t.pump();
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await t.pump();
    expect(results, isEmpty);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpAndSettle();
    expect(results, [null]);
  });
}

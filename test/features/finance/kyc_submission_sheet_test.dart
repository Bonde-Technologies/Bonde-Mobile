import 'dart:async';

import 'package:bonde/features/finance/kyc_submission_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<
    (
      GlobalKey<NavigatorState>,
      List<KycReceiptAction?>,
      StreamController<bool>,
      void Function(),
    )
  >
  open(
    WidgetTester t, {
    KycReceiptData data = const KycReceiptData(
      stage: KycReceiptStage.processing,
      requiresConsent: true,
    ),
  }) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    var active = true;
    final changes = StreamController<bool>.broadcast(sync: true);
    addTearDown(changes.close);
    final nav = GlobalKey<NavigatorState>();
    final results = <KycReceiptAction?>[];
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
                results.add(
                  await KycSubmissionSheet.show(
                    context,
                    data: data,
                    isOwnerActive: () => active,
                    ownerChanges: changes.stream,
                  ),
                );
              },
              child: const Text('REOPEN'),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('REOPEN'));
    await t.pumpAndSettle();
    return (
      nav,
      results,
      changes,
      () {
        active = false;
        changes.add(false);
      },
    );
  }

  for (final exit in [
    'home',
    'consent',
    'refresh',
    'close',
    'barrier',
    'Back',
    'drag',
  ]) {
    testWidgets('$exit settles once after dismissal and retains presenter', (
      t,
    ) async {
      final (_, results, _, _) = await open(t);
      switch (exit) {
        case 'home':
          await t.ensureVisible(find.byKey(const ValueKey('kyc-receipt-home')));
          await t.tap(find.byKey(const ValueKey('kyc-receipt-home')));
        case 'consent':
          await t.ensureVisible(
            find.byKey(const ValueKey('kyc-receipt-consent')),
          );
          await t.tap(find.byKey(const ValueKey('kyc-receipt-consent')));
        case 'refresh':
          await t.ensureVisible(
            find.byKey(const ValueKey('kyc-receipt-refresh')),
          );
          await t.tap(find.byKey(const ValueKey('kyc-receipt-refresh')));
        case 'close':
          await t.tap(find.byKey(const ValueKey('kyc-receipt-close')));
        case 'barrier':
          await t.tapAt(const Offset(195, 5));
        case 'Back':
          await t.binding.handlePopRoute();
        case 'drag':
          await t.dragFrom(
            t.getTopLeft(find.byKey(const ValueKey('kyc-receipt-surface'))) +
                const Offset(190, 20),
            const Offset(0, 900),
          );
      }
      await t.pump();
      if (exit != 'drag') expect(results, isEmpty);
      await t.pumpAndSettle();
      expect(results, hasLength(1));
      expect(results.single, switch (exit) {
        'home' => KycReceiptAction.home,
        'consent' => KycReceiptAction.consent,
        'refresh' => KycReceiptAction.refresh,
        _ => KycReceiptAction.dismissed,
      });
      expect(find.text('REOPEN'), findsOneWidget);
    });
  }
  testWidgets(
    'mixed repeated and stale actions never pop presenter or a covering route',
    (t) async {
      final (nav, results, _, _) = await open(t);
      final home = t
          .widget<FilledButton>(find.byKey(const ValueKey('kyc-receipt-home')))
          .onPressed!;
      final close = t
          .widget<IconButton>(find.byKey(const ValueKey('kyc-receipt-close')))
          .onPressed!;
      home();
      close();
      home();
      await t.pumpAndSettle();
      expect(results, [KycReceiptAction.home]);
      expect(find.text('REOPEN'), findsOneWidget);
      unawaited(
        nav.currentState!.push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('COVER')),
          ),
        ),
      );
      await t.pumpAndSettle();
      home();
      close();
      await t.pump();
      expect(find.text('COVER'), findsOneWidget);
    },
  );
  testWidgets(
    'covered receipt retires every handoff and exposes neutral Close on return',
    (t) async {
      final (nav, results, _, _) = await open(t);
      final home = t
          .widget<FilledButton>(find.byKey(const ValueKey('kyc-receipt-home')))
          .onPressed!;
      unawaited(
        nav.currentState!.push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('COVER')),
          ),
        ),
      );
      await t.pumpAndSettle();
      home();
      expect(find.text('COVER'), findsOneWidget);
      nav.currentState!.pop();
      await t.pumpAndSettle();
      expect(find.text('Refresh your verification'), findsOneWidget);
      expect(find.byKey(const ValueKey('kyc-receipt-home')), findsNothing);
      await t.tap(find.byKey(const ValueKey('kyc-receipt-close')));
      await t.pumpAndSettle();
      expect(results, [null]);
    },
  );
  testWidgets('account invalidation retires current receipt without handoff', (
    t,
  ) async {
    final (_, results, _, invalidate) = await open(t);
    invalidate();
    await t.pumpAndSettle();
    expect(results, [null]);
    expect(find.text('REOPEN'), findsOneWidget);
  });
  testWidgets('background during Home reverse animation discards its intent', (
    t,
  ) async {
    final (_, results, _, _) = await open(t);
    await t.ensureVisible(find.byKey(const ValueKey('kyc-receipt-home')));
    await t.tap(find.byKey(const ValueKey('kyc-receipt-home')));
    await t.pump();
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await t.pump();
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpAndSettle();
    expect(results, [null]);
  });
  for (final stage in KycReceiptStage.values) {
    testWidgets(
      '$stage has one truthful timeline with no NIN receipt or turnaround promise',
      (t) async {
        await open(t, data: KycReceiptData(stage: stage));
        expect(
          find.byKey(const ValueKey('kyc-receipt-timeline')),
          findsOneWidget,
        );
        expect(find.textContaining('NIN'), findsNothing);
        expect(find.textContaining('24'), findsNothing);
        expect(find.text('Banking request'), findsOneWidget);
        expect(find.text('Provider confirmation'), findsOneWidget);
        expect(find.text('Banking setup'), findsOneWidget);
        expect(
          find.text(
            stage == KycReceiptStage.ready
                ? 'Banking verified'
                : stage == KycReceiptStage.review
                ? 'Verification needs review'
                : 'Details submitted',
          ),
          findsOneWidget,
        );
      },
    );
  }
}

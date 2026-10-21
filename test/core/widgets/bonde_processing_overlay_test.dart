import 'dart:async';

import 'package:bonde/core/services/app_processing.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:bonde/core/widgets/bonde_processing_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('overlapping work stays busy until every operation finishes', () async {
    final processing = AppProcessing();
    final first = processing.begin();
    final second = processing.begin();
    first();
    first(); // Releasing the same operation twice must not clear another.
    expect(processing.isProcessing, isTrue);
    second();
    expect(processing.isProcessing, isFalse);
  });

  test('a failed operation always releases processing', () async {
    final processing = AppProcessing();
    await expectLater(
      processing.run<void>(() async => throw StateError('failed')),
      throwsStateError,
    );
    expect(processing.isProcessing, isFalse);
  });

  testWidgets('overlay blocks page and sheet actions until work finishes', (
    tester,
  ) async {
    final processing = AppProcessing();
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: BondeTheme.dark(),
        builder: (_, child) =>
            BondeProcessingOverlay(processing: processing, child: child!),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                builder: (_) => TextButton(
                  onPressed: () => taps++,
                  child: const Text('Sheet action'),
                ),
              ),
              child: const Text('Open sheet'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open sheet'));
    await tester.pumpAndSettle();
    final finish = processing.begin();
    await tester.pump();
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.text('Sheet action'), warnIfMissed: false);
    expect(taps, 0);
    finish();
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.tap(find.text('Sheet action'));
    expect(taps, 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('local action processing ends after its work completes', (
    tester,
  ) async {
    final done = Completer<void>();
    var busy = false;
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) => BondeProcessingOverlay(child: child!),
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: BondeButton.primary(
              isLoading: busy,
              label: 'Save',
              onPressed: () async {
                setState(() => busy = true);
                await done.future;
                setState(() => busy = false);
              },
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Save'));
    await tester.pump();
    await tester.pump();
    expect(AppProcessing.instance.isProcessing, isTrue);
    expect(
      find.byKey(const ValueKey('bonde-processing-barrier')),
      findsOneWidget,
    );
    done.complete();
    await tester.pumpAndSettle();
    expect(AppProcessing.instance.isProcessing, isFalse);
    expect(
      find.byKey(const ValueKey('bonde-processing-barrier')),
      findsNothing,
    );
  });

  testWidgets(
    'a source page awaiting navigation does not mask its destination',
    (tester) async {
      var busy = false;
      await tester.pumpWidget(
        MaterialApp(
          builder: (_, child) => BondeProcessingOverlay(child: child!),
          home: StatefulBuilder(
            builder: (context, setState) => Scaffold(
              body: BondeButton.primary(
                isLoading: busy,
                label: 'Open destination',
                onPressed: () async {
                  setState(() => busy = true);
                  await Navigator.push<void>(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          const Scaffold(body: Text('Destination skeleton')),
                    ),
                  );
                  setState(() => busy = false);
                },
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open destination'));
      await tester.pumpAndSettle();
      expect(find.text('Destination skeleton'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('bonde-processing-barrier')),
        findsNothing,
      );
    },
  );

  test(
    'request overlays are attached to the screen where they started',
    () async {
      final processing = AppProcessing();
      processing.setScope('/source');
      final finishSource = processing.begin();
      expect(processing.isProcessing, isTrue);
      processing.setScope('/destination');
      expect(processing.isProcessing, isFalse);
      final finishDestination = processing.begin();
      finishSource();
      expect(processing.isProcessing, isTrue);
      finishDestination();
      expect(processing.isProcessing, isFalse);
    },
  );
}

import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_bottom_nav_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/asset_mock.dart';
import '../../helpers/set_design_size.dart';

void main() {
  Widget wrap({
    required int currentIndex,
    required ValueChanged<int> onDestinationSelected,
    VoidCallback? onActionTap,
  }) => MaterialApp(
    theme: BondeTheme.dark(),
    home: Scaffold(
      bottomNavigationBar: BondeBottomNavBar(
        currentIndex: currentIndex,
        onDestinationSelected: onDestinationSelected,
        onActionTap: onActionTap,
      ),
      body: const SizedBox.shrink(),
    ),
  );

  ColorFilter colorFilterOf(WidgetTester tester, int nodeIndex) {
    final filtered = tester
        .widgetList<ColorFiltered>(find.byType(ColorFiltered))
        .toList();
    return filtered[nodeIndex].colorFilter;
  }

  testWidgets('renders all four tab labels', (tester) async {
    setDesignSize(tester);
    mockImageAssets(tester);
    await tester.pumpWidget(
      wrap(currentIndex: 0, onDestinationSelected: (_) {}),
    );

    for (final label in ['Home', 'Wallet', 'Card', 'Transaction']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.byType(ColorFiltered), findsNWidgets(4));
    await tester.pump();
  });

  testWidgets('tints active tab with brand color and inactive with white', (
    tester,
  ) async {
    setDesignSize(tester);
    mockImageAssets(tester);
    await tester.pumpWidget(
      wrap(currentIndex: 0, onDestinationSelected: (_) {}),
    );
    await tester.pump();

    // Tab order: Home, Wallet, [action], Card, Transaction.
    expect(
      colorFilterOf(tester, 0),
      const ColorFilter.mode(Brand.primary, BlendMode.srcIn),
    );
    expect(
      colorFilterOf(tester, 1),
      const ColorFilter.mode(Colors.white, BlendMode.srcIn),
    );
    expect(
      colorFilterOf(tester, 2),
      const ColorFilter.mode(Colors.white, BlendMode.srcIn),
    );
    expect(
      colorFilterOf(tester, 3),
      const ColorFilter.mode(Colors.white, BlendMode.srcIn),
    );
  });

  testWidgets('notifies parent when a tab is tapped', (tester) async {
    setDesignSize(tester);
    mockImageAssets(tester);
    int? selected;
    await tester.pumpWidget(
      wrap(currentIndex: 0, onDestinationSelected: (index) => selected = index),
    );
    await tester.pump();

    await tester.tap(find.text('Wallet'));
    expect(selected, 1);

    await tester.tap(find.text('Transaction'));
    expect(selected, 3);
  });

  testWidgets('does not overflow on a narrow screen', (tester) async {
    setDesignSize(tester);
    mockImageAssets(tester);
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      wrap(currentIndex: 1, onDestinationSelected: (_) {}),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Wallet'), findsOneWidget);
    expect(find.text('Transaction'), findsOneWidget);
  });

  testWidgets('fires onActionTap when the center action is tapped', (
    tester,
  ) async {
    setDesignSize(tester);
    mockImageAssets(tester);
    var tapped = false;
    await tester.pumpWidget(
      wrap(
        currentIndex: 0,
        onDestinationSelected: (_) {},
        onActionTap: () => tapped = true,
      ),
    );
    await tester.pump();

    await tester.tap(find.byKey(const Key('bonde-nav-action')));
    expect(tapped, isTrue);
  });
  testWidgets(
    '200% labels remain whole and every destination scrolls into view',
    (tester) async {
      setDesignSize(tester);
      mockImageAssets(tester);
      tester.view.physicalSize = const Size(320, 568);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final selected = <int>[];
      await tester.pumpWidget(
        wrap(
          currentIndex: 0,
          onDestinationSelected: selected.add,
          onActionTap: () => selected.add(99),
        ),
      );
      await tester.pumpAndSettle();
      for (final label in ['Home', 'Wallet', 'Card', 'Transaction']) {
        final text = find.text(label);
        await tester.ensureVisible(text);
        await tester.pumpAndSettle();
        expect(text.hitTestable(), findsOneWidget);
        final paragraph = tester.renderObject<RenderParagraph>(text);
        expect(paragraph.didExceedMaxLines, isFalse);
        expect(paragraph.size.height, lessThan(40));
        await tester.tap(text);
      }
      expect(selected, [0, 1, 2, 3]);
      expect(find.byType(FittedBox), findsNothing);
    },
  );
  testWidgets('keyboard traverses Home Wallet AI Card Transaction in order', (
    tester,
  ) async {
    setDesignSize(tester);
    mockImageAssets(tester);
    final selected = <int>[];
    await tester.pumpWidget(
      wrap(
        currentIndex: 0,
        onDestinationSelected: selected.add,
        onActionTap: () => selected.add(99),
      ),
    );
    await tester.pumpAndSettle();
    for (var i = 0; i < 5; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
    }
    expect(selected, [0, 1, 99, 2, 3]);
  });
  testWidgets(
    'large-text navigation reveals selected destination on open and change',
    (tester) async {
      setDesignSize(tester);
      tester.view.physicalSize = const Size(320, 568);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      mockImageAssets(tester);
      await tester.pumpWidget(
        wrap(currentIndex: 3, onDestinationSelected: (_) {}),
      );
      await tester.pumpAndSettle();
      expect(find.text('Transaction').hitTestable(), findsOneWidget);
      expect(
        tester.widget<Scrollbar>(find.byType(Scrollbar)).thumbVisibility,
        true,
      );
      await tester.pumpWidget(
        wrap(currentIndex: 0, onDestinationSelected: (_) {}),
      );
      await tester.pumpAndSettle();
      expect(find.text('Home').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

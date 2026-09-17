import 'dart:convert';

import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_bottom_nav_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Minimal 1x1 transparent PNG so `Image.asset` can decode in tests.
const List<int> _transparentPng = <int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, //
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52, //
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, //
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, //
  0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41, //
  0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00, //
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, //
  0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, //
  0x42, 0x60, 0x82,
];

const List<String> _navbarAssets = <String>[
  'assets/icons/navbar/home.png',
  'assets/icons/navbar/wallet.png',
  'assets/icons/navbar/card.png',
  'assets/icons/navbar/transaction.png',
  'assets/icons/navbar/logomark.png',
];

void _mockImageAssets(WidgetTester tester) {
  final ByteData manifest = const StandardMessageCodec().encodeMessage(
    <String, Object>{
      for (final String asset in _navbarAssets)
        asset: <Object?>[
          <String, Object?>{'asset': asset, 'dpr': null},
        ],
    },
  )!;

  tester.binding.defaultBinaryMessenger.setMockMessageHandler(
    'flutter/assets',
    (message) async {
      if (message == null) return null;
      final String key = utf8.decode(
        message.buffer.asUint8List(
          message.offsetInBytes,
          message.lengthInBytes,
        ),
      );
      if (key == 'AssetManifest.bin') return manifest;
      return ByteData.sublistView(Uint8List.fromList(_transparentPng));
    },
  );
}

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
    _mockImageAssets(tester);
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
    _mockImageAssets(tester);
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
    _mockImageAssets(tester);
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
    _mockImageAssets(tester);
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
    _mockImageAssets(tester);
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
}

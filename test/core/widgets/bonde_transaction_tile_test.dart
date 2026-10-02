import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_transaction_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/asset_mock.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(
    theme: BondeTheme.dark(),
    home: Scaffold(body: Center(child: child)),
  );

  TextStyle? styleOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style;

  Future<void> pump(
    WidgetTester tester,
    BondeTransactionTile tile, {
    List<String>? assets,
  }) async {
    if (assets != null) mockImageAssets(tester, assets: assets);
    await tester.pumpWidget(wrap(tile));
    await tester.pump();
  }

  group('content', () {
    testWidgets('renders title and formatted amount', (tester) async {
      await pump(
        tester,
        const BondeTransactionTile(title: 'Netflix.com', amount: '₦2,500.00'),
      );

      expect(find.text('Netflix.com'), findsOneWidget);
      expect(find.text('₦2,500.00'), findsOneWidget);
    });

    testWidgets('renders the subtitle when provided', (tester) async {
      await pump(
        tester,
        const BondeTransactionTile(
          title: 'Netflix.com',
          amount: '₦2,500.00',
          subtitle: 'Today, 10:12 AM',
        ),
      );

      expect(find.text('Today, 10:12 AM'), findsOneWidget);
    });

    testWidgets('omits the subtitle when null', (tester) async {
      await pump(
        tester,
        const BondeTransactionTile(title: 'Netflix.com', amount: '₦2,500.00'),
      );

      expect(find.byType(Text), findsNWidgets(2));
    });

    testWidgets('title uses onSurface bold and subtitle onSurfaceVariant', (
      tester,
    ) async {
      await pump(
        tester,
        const BondeTransactionTile(
          title: 'Netflix.com',
          amount: '₦2,500.00',
          subtitle: 'Today, 10:12 AM',
        ),
      );

      final title = styleOf(tester, 'Netflix.com');
      expect(title?.color, Brand.onSurface);
      expect(title?.fontWeight, FontWeight.bold);

      final subtitle = styleOf(tester, 'Today, 10:12 AM');
      expect(subtitle?.color, Brand.onSurfaceVariant);
      expect(subtitle?.fontWeight, FontWeight.w400);
    });
  });

  group('amount direction', () {
    testWidgets('positive amount uses Brand.success', (tester) async {
      await pump(
        tester,
        const BondeTransactionTile(
          title: 'Salary',
          amount: '+₦150,000.00',
          isPositive: true,
        ),
      );

      expect(styleOf(tester, '+₦150,000.00')?.color, Brand.success);
    });

    testWidgets('negative amount uses onSurface', (tester) async {
      await pump(
        tester,
        const BondeTransactionTile(title: 'Netflix.com', amount: '₦2,500.00'),
      );

      expect(styleOf(tester, '₦2,500.00')?.color, Brand.onSurface);
    });
  });

  group('leading', () {
    testWidgets('renders the leading icon inside the badge', (tester) async {
      await pump(
        tester,
        const BondeTransactionTile(
          title: 'Netflix.com',
          amount: '₦2,500.00',
          leadingIcon: Icons.tv_rounded,
        ),
      );

      expect(find.byIcon(Icons.tv_rounded), findsOneWidget);
    });

    testWidgets('renders a leading asset image', (tester) async {
      await pump(
        tester,
        const BondeTransactionTile(
          title: 'Netflix.com',
          amount: '₦2,500.00',
          leadingAsset: 'assets/icons/navbar/home.png',
        ),
        assets: <String>['assets/icons/navbar/home.png'],
      );

      expect(find.byType(Image), findsOneWidget);
      expect(
        (tester.widget<Image>(find.byType(Image)).image as AssetImage)
            .assetName,
        'assets/icons/navbar/home.png',
      );
    });

    testWidgets('leading asset wins over leading icon', (tester) async {
      await pump(
        tester,
        const BondeTransactionTile(
          title: 'Netflix.com',
          amount: '₦2,500.00',
          leadingIcon: Icons.tv_rounded,
          leadingAsset: 'assets/icons/navbar/home.png',
        ),
        assets: <String>['assets/icons/navbar/home.png'],
      );

      expect(find.byType(Image), findsOneWidget);
      expect(find.byIcon(Icons.tv_rounded), findsNothing);
    });

    testWidgets('no leading renders no badge', (tester) async {
      await pump(
        tester,
        const BondeTransactionTile(title: 'Netflix.com', amount: '₦2,500.00'),
      );

      expect(find.byIcon(Icons.tv_rounded), findsNothing);
      expect(find.byType(Image), findsNothing);
    });
  });

  group('status badge', () {
    Future<void> pumpStatus(
      WidgetTester tester,
      BondeTransactionStatus status,
    ) => pump(
      tester,
      BondeTransactionTile(
        title: 'Netflix.com',
        amount: '₦2,500.00',
        status: status,
      ),
    );

    testWidgets('is hidden when status is null', (tester) async {
      await pump(
        tester,
        const BondeTransactionTile(title: 'Netflix.com', amount: '₦2,500.00'),
      );

      expect(find.text('Pending'), findsNothing);
      expect(find.text('Successful'), findsNothing);
    });

    testWidgets('pending renders a warning badge', (tester) async {
      await pumpStatus(tester, BondeTransactionStatus.pending);

      expect(find.text('Pending'), findsOneWidget);
      expect(styleOf(tester, 'Pending')?.color, Brand.warning);
    });

    testWidgets('successful renders a success badge', (tester) async {
      await pumpStatus(tester, BondeTransactionStatus.successful);

      expect(find.text('Successful'), findsOneWidget);
      expect(styleOf(tester, 'Successful')?.color, Brand.success);
    });

    testWidgets('failed renders an error badge', (tester) async {
      await pumpStatus(tester, BondeTransactionStatus.failed);

      expect(find.text('Failed'), findsOneWidget);
      expect(styleOf(tester, 'Failed')?.color, Brand.error);
    });

    testWidgets('declined renders an error badge', (tester) async {
      await pumpStatus(tester, BondeTransactionStatus.declined);

      expect(find.text('Declined'), findsOneWidget);
      expect(styleOf(tester, 'Declined')?.color, Brand.error);
    });
  });

  group('chevron and divider', () {
    testWidgets('chevron is hidden by default', (tester) async {
      await pump(
        tester,
        const BondeTransactionTile(title: 'Netflix.com', amount: '₦2,500.00'),
      );

      expect(find.byIcon(Icons.chevron_right_rounded), findsNothing);
    });

    testWidgets('renders the chevron when enabled', (tester) async {
      await pump(
        tester,
        const BondeTransactionTile(
          title: 'Netflix.com',
          amount: '₦2,500.00',
          showChevron: true,
        ),
      );

      expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
    });

    testWidgets('divider is hidden by default', (tester) async {
      await pump(
        tester,
        const BondeTransactionTile(title: 'Netflix.com', amount: '₦2,500.00'),
      );

      expect(find.byType(Divider), findsNothing);
    });

    testWidgets('renders the divider when enabled', (tester) async {
      await pump(
        tester,
        const BondeTransactionTile(
          title: 'Netflix.com',
          amount: '₦2,500.00',
          showDivider: true,
        ),
      );

      expect(find.byType(Divider), findsOneWidget);
    });

    testWidgets('long text and amount do not overflow', (tester) async {
      await pump(
        tester,
        const BondeTransactionTile(
          title:
              'Netflix.com subscription renewal for the monthly premium plan',
          amount: '₦1,250,000.00',
          subtitle: 'Today at 10:12 AM from Bonde virtual card ending 3090',
          leadingIcon: Icons.tv_rounded,
          isPositive: true,
          status: BondeTransactionStatus.successful,
          showChevron: true,
          showDivider: true,
        ),
      );

      expect(tester.takeException(), isNull);
    });
  });

  group('interaction', () {
    testWidgets('fires onTap when tapped', (tester) async {
      var tapped = false;
      await pump(
        tester,
        BondeTransactionTile(
          title: 'Netflix.com',
          amount: '₦2,500.00',
          onTap: () => tapped = true,
        ),
      );

      await tester.tap(find.text('Netflix.com'));
      expect(tapped, isTrue);
    });

    testWidgets('null onTap is inert', (tester) async {
      await pump(
        tester,
        const BondeTransactionTile(title: 'Netflix.com', amount: '₦2,500.00'),
      );

      await tester.tap(find.text('Netflix.com'), warnIfMissed: false);
      expect(tester.takeException(), isNull);
    });
  });
}

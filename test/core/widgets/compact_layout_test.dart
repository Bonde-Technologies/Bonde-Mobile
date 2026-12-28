import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_bottom_nav_bar.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:bonde/core/widgets/bonde_text_field.dart';
import 'package:bonde/features/home/presentation/widgets/kyc_banner.dart';
import 'package:bonde/features/home/presentation/widgets/phone_verification_banner.dart';
import 'package:bonde/features/home/presentation/widgets/verification_banner_carousel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/asset_mock.dart';
import '../../helpers/viewport.dart';

void main() {
  testWidgets('wider phones gain room without enlarging type and widgets', (
    tester,
  ) async {
    Future<List<double>> measure(Size size) async {
      setViewport(tester, size);
      late List<double> sizes;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              sizes = [
                context.dsW(100),
                context.dsH(100),
                context.dsSp(32),
                context.dsR(16),
              ];
              expect(context.dsSp(12), greaterThanOrEqualTo(12));
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      return sizes;
    }

    final baseline = await measure(const Size(390, 844));
    expect(baseline, [100, 100, 32, 16]);
    expect(await measure(const Size(430, 932)), baseline);
    expect(await measure(const Size(768, 1024)), baseline);
    await measure(const Size(320, 568));
  });

  test(
    'light and dark themes retain reference type sizes and glyph fallback',
    () {
      for (final theme in [BondeTheme.light(), BondeTheme.dark()]) {
        expect(theme.textTheme.bodyLarge!.fontSize, 16);
        expect(theme.textTheme.bodyMedium!.fontSize, 14);
        expect(theme.textTheme.headlineSmall!.fontSize, 24);
        expect(theme.textTheme.bodyLarge!.fontFamily, 'Geist');
        expect(
          theme.textTheme.bodyLarge!.fontFamilyFallback,
          contains('Inter'),
        );
        expect(theme.appBarTheme.titleTextStyle!.fontSize, 16);
        expect(theme.appBarTheme.titleTextStyle!.fontWeight, FontWeight.w500);
        expect(theme.appBarTheme.titleTextStyle!.height, 1);
      }
    },
  );

  for (final dark in [false, true]) {
    testWidgets(
      'reference-density form keeps full tap targets in ${dark ? 'dark' : 'light'} mode',
      (tester) async {
        final controller = TextEditingController();
        addTearDown(controller.dispose);
        setViewport(tester, const Size(320, 568));
        mockImageAssets(tester);
        await tester.pumpWidget(
          MaterialApp(
            theme: dark ? BondeTheme.dark() : BondeTheme.light(),
            home: Scaffold(
              body: Column(
                children: [
                  BondeTextField.password(controller: controller),
                  BondeButton.primary(onPressed: () {}, label: 'Continue'),
                ],
              ),
            ),
          ),
        );
        await tester.pump();
        final field = tester.getSize(find.byType(TextField));
        final button = tester.getSize(find.byType(FilledButton));
        expect(field.height, inInclusiveRange(48, 56));
        expect(button.height, 56);
        expect(
          tester.getSize(find.byTooltip('Show')).height,
          greaterThanOrEqualTo(48),
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final scale in [1.0, 2.0]) {
    testWidgets(
      'navigation and verification fit a short phone at ${scale}x text',
      (tester) async {
        setViewport(tester, const Size(320, 568));
        mockImageAssets(tester);
        await tester.pumpWidget(
          MaterialApp(
            theme: BondeTheme.dark(),
            home: MediaQuery(
              data: MediaQueryData(
                size: const Size(320, 568),
                padding: const EdgeInsets.only(bottom: 34),
                textScaler: TextScaler.linear(scale),
              ),
              child: Scaffold(
                body: SingleChildScrollView(
                  child: VerificationBannerCarousel(
                    banners: [
                      PhoneVerificationBanner(
                        isPhoneVerified: false,
                        onVerifyPressed: () {},
                        onSkipPressed: () {},
                        onCancelPressed: () {},
                      ),
                      KycBanner(onAction: () {}),
                    ],
                  ),
                ),
                bottomNavigationBar: BondeBottomNavBar(
                  currentIndex: 0,
                  onDestinationSelected: (_) {},
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(
          tester.getRect(find.text('Home')).bottom,
          lessThanOrEqualTo(568 - 34),
        );
        expect(
          tester
              .getSize(find.byKey(const Key('bonde-nav-action')))
              .shortestSide,
          greaterThanOrEqualTo(48),
        );
        if (scale == 1) {
          expect(
            tester.getSize(find.byType(BondeBottomNavBar)).height,
            lessThan(100),
          );
        }
        await tester.tap(find.byTooltip('Next verification reminder'));
        await tester.pumpAndSettle();
        expect(find.text('Verify your banking details'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}

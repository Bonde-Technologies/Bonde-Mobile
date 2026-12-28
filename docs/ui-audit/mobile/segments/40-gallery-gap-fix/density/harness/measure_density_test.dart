import 'dart:convert';
import 'dart:io';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:bonde/features/auth/presentation/widgets/auth_entry_widgets.dart';
import 'package:bonde/features/home/presentation/widgets/home_balance_card.dart';
import 'package:bonde/features/profile/presentation/billing_screens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../../../../../../test/helpers/billing_fixtures.dart';

void main() {
  testWidgets('record actual default and large-text component geometry', (
    t,
  ) async {
    await (FontLoader(
      'Geist',
    )..addFont(rootBundle.load('assets/fonts/Geist-Variable.ttf'))).load();
    await (FontLoader(
      'Inter',
    )..addFont(rootBundle.load('assets/fonts/Inter-Variable.ttf'))).load();
    final f = BillingFixture();
    await f.setup();
    addTearDown(f.dispose);
    final records = <String, dynamic>{};
    await f.mount(
      t,
      AuthEntryPage(
        title: 'Sign Up',
        subtitle: 'Let’s Create your account',
        children: [AuthEntryButton(label: 'Auth action', onPressed: () {})],
      ),
    );
    records['auth_390_1x'] = {
      'headingFont': t.widget<Text>(find.text('Sign Up')).style!.fontSize,
      'subtitleFont': t
          .widget<Text>(find.text('Let’s Create your account'))
          .style!
          .fontSize,
      'headingLineHeightMultiplier': t
          .widget<Text>(find.text('Sign Up'))
          .style!
          .height,
      'subtitleLineHeightMultiplier': t
          .widget<Text>(find.text('Let’s Create your account'))
          .style!
          .height,
      'actionHeight': t.getSize(find.byType(FilledButton)).height,
    };
    await f.mount(
      t,
      const Scaffold(
        body: Align(
          alignment: Alignment.topCenter,
          child: HomeBalanceCard(balance: '₦100.00', active: true),
        ),
      ),
    );
    records['home_390_1x'] = {
      'balanceFont': t
          .widget<Text>(
            find.descendant(
              of: find.byKey(const ValueKey('home-balance-amount')),
              matching: find.byType(Text),
            ),
          )
          .style!
          .fontSize,
      'cardHeight': t
          .getSize(find.byKey(const ValueKey('home-balance-surface')))
          .height,
    };
    for (final cfg in [
      (const Size(390, 844), 1.0),
      (const Size(320, 568), 2.0),
    ]) {
      t.platformDispatcher.textScaleFactorTestValue = cfg.$2;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await f.mount(t, CreditPacksScreen(key: ValueKey(cfg)), size: cfg.$1);
      final button = find.ancestor(
        of: find.text('Continue'),
        matching: find.byType(FilledButton),
      );
      final heading = t.widget<Text>(find.text('10 credits'));
      final card = t.widget<Container>(
        find
            .ancestor(
              of: find.text('10 credits'),
              matching: find.byType(Container),
            )
            .first,
      );
      final decoration = card.decoration! as BoxDecoration;
      final context = t.element(find.byType(CreditPacksScreen));
      expect(heading.style!.fontSize, 28);
      expect((decoration.borderRadius! as BorderRadius).topLeft.x, 16);
      expect((card.padding! as EdgeInsets).left, 20);
      expect(
        t.getSize(button).height,
        cfg.$2 == 1 ? 56 : greaterThanOrEqualTo(72),
      );
      records['packs_${cfg.$1.width.toInt()}_${cfg.$2}x'] = <String, dynamic>{
        'headingFontBeforeOSTextScaling': heading.style!.fontSize,
        'renderedContinueHeight': t.getSize(button).height,
        'continueFontBeforeOSTextScaling': t
            .widget<Text>(find.text('Continue'))
            .style!
            .fontSize,
        'cardRadius': (decoration.borderRadius! as BorderRadius).topLeft.x,
        'unselectedCardHeight': t.getSize(find.descendant(of: find.ancestor(of: find.text('10 credits'), matching: find.byType(Container)).first, matching: find.byType(DecoratedBox)).first).height,
        'cardWidth': t.getSize(find.descendant(of: find.ancestor(of: find.text('10 credits'), matching: find.byType(Container)).first, matching: find.byType(DecoratedBox)).first).width,
        'cardPadding': (card.padding! as EdgeInsets).left,
        'dsW16': context.dsW(16),
        'dsSp24': context.dsSp(24),
        'pageHeaderFontBeforeOSTextScaling': Theme.of(context).appBarTheme.titleTextStyle!.fontSize,
        'pageHeaderWeight': Theme.of(context).appBarTheme.titleTextStyle!.fontWeight!.value,
        'pageHeaderLineHeight': Theme.of(context).appBarTheme.titleTextStyle!.height,
      };
      await t.ensureVisible(find.text('10 credits'));
      await t.tap(find.text('10 credits'));
      await t.pumpAndSettle();
      final chosen = t.widget<Container>(
        find
            .ancestor(
              of: find.text('10 credits'),
              matching: find.byType(Container),
            )
            .first,
      );
      final chosenDecoration = chosen.decoration! as BoxDecoration;
      expect(chosenDecoration.border!.top.color, const Color(0xFFFF4B00));
      records['packs_${cfg.$1.width.toInt()}_${cfg.$2}x']['selectedBorderArgb'] =
          chosenDecoration.border!.top.color.toARGB32().toRadixString(16);
      final chosenSurface = find.descendant(of: find.ancestor(of: find.text('10 credits'), matching: find.byType(Container)).first, matching: find.byType(DecoratedBox)).first;
      records['packs_${cfg.$1.width.toInt()}_${cfg.$2}x']['selectedCardHeight'] = t.getSize(chosenSurface).height;
      if (cfg.$2 == 1) {
        expect(records['packs_390_1.0x']['unselectedCardHeight'], 147);
        expect(t.getSize(chosenSurface).height, 127);
        expect(t.getSize(chosenSurface).width, 358);
      }

    }
    expect(t.takeException(), isNull);
    File(
      'docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/component-measurements.json',
    ).writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert(records) + '\n',
    );
  });
}

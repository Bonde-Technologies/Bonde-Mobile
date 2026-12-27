import '../../../../39-consolidated-final-mobile-fix/harness/sweep/capture_fonts.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/finance/finance_setup_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import '../../../../../entry_audit_test.dart' as fonts;
import '../../../../../../../../test/helpers/legacy_finance_fakes.dart';
import '../../../../../../../../test/helpers/passcode_entry_fakes.dart';
import '../../../../../../../../test/features/finance/kyc_entry_screen_test.dart'
    show enterKycBvn;
import '../../../../17-unified-banking-details/harness/finance_setup_screen_before.dart' as old;

const phase = String.fromEnvironment('PHASE', defaultValue: 'before');
final output =
    '${Directory.current.path}/docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/17-unified-banking-details';
Future<void> snap(WidgetTester t, GlobalKey key, String name) async {
  await t.runAsync(() async {
    await Future<void>.delayed(const Duration(milliseconds: 80));
  });
  await t.pump();
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File(
      '$output/$phase/$name.png',
    ).writeAsBytesSync(bytes!.buffer.asUint8List());
    image.dispose();
  });
  expect(t.takeException(), isNull);
}

void main() { setUpAll(loadFallbackFont);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/17-unified-banking-details/after').createSync(recursive:true);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/17-unified-banking-details/before').createSync(recursive:true);
  final sizes = [
    ('390x844', const Size(390, 844), 47.0, 34.0, 1.0, 0.0),
    ('320x568', const Size(320, 568), 20.0, 0.0, 1.0, 0.0),
    ('360x640-text150', const Size(360, 640), 24.0, 24.0, 1.5, 0.0),
    ('414x896', const Size(414, 896), 44.0, 34.0, 1.0, 0.0),
    ('430x932-text200', const Size(430, 932), 59.0, 34.0, 2.0, 0.0),
    ('568x320-landscape', const Size(568, 320), 0.0, 24.0, 1.0, 0.0),
    ('600x960-foldable', const Size(600, 960), 24.0, 24.0, 1.5, 0.0),
    ('320x568-text200', const Size(320, 568), 20.0, 0.0, 2.0, 0.0),
    ('844x390-notched', const Size(844, 390), 0.0, 21.0, 1.0, 0.0),
    ('844x390-notched-text200', const Size(844, 390), 0.0, 21.0, 2.0, 0.0),
    ('390x844-keyboard', const Size(390, 844), 47.0, 34.0, 1.0, 300.0),
  ];
  for (final size in sizes) {
    for (final scene in ['bank-entry', 'bank-details', 'card-details']) {
      testWidgets('$phase $scene ${size.$1}', (t) async {
        await fonts.setup(t);
        await (FontLoader(
          'Inter',
        )..addFont(rootBundle.load('assets/fonts/Inter-Variable.ttf'))).load();
        await (FontLoader('Roboto')..addFont(
              Future.value(
                ByteData.sublistView(
                  File(
                    '/home/pappy-coder/snap/flutter/common/flutter/engine/src/flutter/txt/third_party/fonts/Roboto-Regular.ttf',
                  ).readAsBytesSync(),
                ),
              ),
            ))
            .load();
        t.view.physicalSize = size.$2;
        t.view.padding = FakeViewPadding(
          top: size.$3,
          bottom: size.$4,
          left: size.$1.contains('notched') ? 44 : 0,
          right: size.$1.contains('notched') ? 44 : 0,
        );
        final fixture = LegacyFinanceFixture()
          ..bankStatus = scene == 'card-details' ? 'READY' : 'PENDING'
          ..profileResult = {
            'id': 'owner',
            'emailVerified': true,
            'fullName': 'Ada Chika Okoro',
            'phone': '+2348000000001',
          };
        final session = EntrySession(unlocked: true, id: 'owner');
        addTearDown(session.close);
        final key = GlobalKey();
        final router = GoRouter(
          initialLocation: '/bank',
          routes: [
            GoRoute(
              path: '/bank',
              builder: (_, _) => phase == 'before'
                  ? old.FinanceSetupScreen(
                      repository: fixture,
                      openConsent: (_) async => true,
                    )
                  : FinanceSetupScreen(
                      repository: fixture,
                      openConsent: (_) async => true,
                    ),
            ),
          ],
        );
        addTearDown(router.dispose);
        await t.pumpWidget(
          BlocProvider<SessionCubit>.value(
            value: session.cubit,
            child: RepaintBoundary(
              key: key,
              child: MaterialApp.router(
                debugShowCheckedModeBanner: false,
                theme: BondeTheme.dark(),
                routerConfig: router,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: TextScaler.linear(size.$5)),
                  child: child!,
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        final open = find.text(
          scene == 'card-details'
              ? 'Complete card setup'
              : 'Complete banking verification',
        );
        await t.ensureVisible(open);
        await t.pumpAndSettle();
        await t.tap(open);
        await t.pumpAndSettle();
        if (phase == 'after' && scene == 'bank-details') await enterKycBvn(t);
        t.view.viewInsets = FakeViewPadding(bottom: size.$6);
        await t.pumpAndSettle();
        final bank = phase == 'after' && scene != 'card-details';
        final scroll = bank
            ? find.byKey(const ValueKey('kyc-scroll'))
            : find.byKey(const ValueKey('legacy-identity-scroll'));
        final scrollable = find
            .descendant(of: scroll, matching: find.byType(Scrollable))
            .first;
        final position = t.state<ScrollableState>(scrollable).position;
        position.jumpTo(0);
        await t.pump();
        await snap(t, key, '$scene-top-${size.$1}');
        position.jumpTo(position.maxScrollExtent);
        await t.pump();
        final action = find.byKey(
          ValueKey(bank ? 'kyc-continue' : 'legacy-identity-continue'),
        );
        await t.ensureVisible(action);
        await t.pumpAndSettle();
        await snap(t, key, '$scene-action-${size.$1}');
        if (phase == 'after') {
          expect(action.hitTestable(), findsOneWidget);
          expect(
            t.getRect(action).bottom,
            lessThanOrEqualTo(size.$2.height - size.$6 - size.$4),
          );
          expect(
            find
                .byKey(ValueKey(bank ? 'kyc-back' : 'legacy-identity-close'))
                .hitTestable(),
            findsOneWidget,
          );
          if (scene != 'bank-entry') {
            final prefix = bank ? 'kyc' : 'identity';
            expect(
              t
                  .widget<TextFormField>(
                    find.byKey(ValueKey('$prefix-firstName')),
                  )
                  .controller!
                  .text,
              'Ada',
            );
            expect(
              t
                  .widget<TextFormField>(
                    find.byKey(ValueKey('$prefix-lastName')),
                  )
                  .controller!
                  .text,
              'Chika Okoro',
            );
            expect(
              t
                  .widget<TextFormField>(find.byKey(ValueKey('$prefix-dob')))
                  .controller!
                  .text,
              isEmpty,
            );
            if (bank)
              expect(
                t
                    .widget<CheckboxListTile>(
                      find.byKey(const ValueKey('kyc-consent')),
                    )
                    .value,
                isFalse,
              );
          }
        }
        expect(fixture.starts, 0);
        expect(fixture.cardStarts, 0);
        await t.pumpWidget(const SizedBox());
        await t.pump();
      });
    }
  }
}

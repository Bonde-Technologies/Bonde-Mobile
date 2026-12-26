import 'dart:io';
import 'dart:ui' as ui;
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/notifications/push_service.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/home/presentation/home_screen.dart';
import 'package:bonde/features/home/presentation/widgets/home_quick_actions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import '../../../entry_audit_test.dart' as fonts;
import '../../../../../../test/helpers/home_header_fakes.dart';
import 'home_quick_actions_before.dart' as old;
import 'home_screen_before.dart' as oldScreen;

const phase = String.fromEnvironment('PHASE', defaultValue: 'before');
final output =
    '${Directory.current.path}/docs/ui-audit/mobile/segments/19-home-quick-actions';
const labels = ['Fund Wallet', 'Create Card', 'Approvals', 'Activity'];
const assets = ['fund_wallet', 'create_card', 'approvals', 'activity'];
Future<void> snap(WidgetTester t, GlobalKey key, String name) async {
  await t.runAsync(() async {
    await Future<void>.delayed(const Duration(milliseconds: 70));
  });
  await t.pump();
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final im = await boundary.toImage(pixelRatio: 1);
    final b = await im.toByteData(format: ui.ImageByteFormat.png);
    File('$output/$phase/$name.png').writeAsBytesSync(b!.buffer.asUint8List());
    im.dispose();
  });
  expect(t.takeException(), isNull);
}

Future<void> fontSetup(WidgetTester t) async {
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
}

void main() {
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
    for (final scene in ['default', 'keyboard-focus', 'long-labels']) {
      testWidgets('$phase $scene ${size.$1}', (t) async {
        await fontSetup(t);
        t.view.physicalSize = size.$2;
        t.view.padding = FakeViewPadding(
          top: size.$3,
          bottom: size.$4,
          left: size.$1.contains('notched') ? 44 : 0,
          right: size.$1.contains('notched') ? 44 : 0,
        );
        t.view.viewInsets = FakeViewPadding(bottom: size.$6);
        final key = GlobalKey();
        final calls = <String>[];
        final text = scene == 'long-labels'
            ? [
                'Fund your Bonde wallet',
                'Create a new virtual card',
                'Review pending approvals',
                'View all transaction activity',
              ]
            : labels;
        final menu = phase == 'before'
            ? old.HomeQuickActions(
                actions: [
                  for (var i = 0; i < 4; i++)
                    old.HomeQuickAction(
                      label: text[i],
                      iconAsset: 'assets/icons/home/${assets[i]}.png',
                      onTap: () => calls.add(text[i]),
                    ),
                ],
              )
            : HomeQuickActions(
                actions: [
                  for (var i = 0; i < 4; i++)
                    HomeQuickAction(
                      label: text[i],
                      iconAsset: 'assets/icons/home/${assets[i]}.png',
                      onTap: () => calls.add(text[i]),
                    ),
                ],
              );
        await t.pumpWidget(
          RepaintBoundary(
            key: key,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: BondeTheme.dark(),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(size.$5)),
                child: child!,
              ),
              home: Scaffold(
                backgroundColor: const Color(0xFF141313),
                body: SafeArea(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 600),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 24,
                        ),
                        child: menu,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        if (scene == 'keyboard-focus') {
          await t.sendKeyEvent(LogicalKeyboardKey.tab);
          await t.pumpAndSettle();
        }
        await snap(t, key, '$scene-top-${size.$1}');
        final action = find.text(text.last);
        await t.ensureVisible(action);
        await t.pumpAndSettle();
        await snap(t, key, '$scene-action-${size.$1}');
        if (phase == 'after') {
          for (final label in text) {
            final control = find.byKey(ValueKey('home-quick-action-$label'));
            await t.ensureVisible(control);
            await t.pumpAndSettle();
            expect(control.hitTestable(), findsOneWidget);
            final tile = find.byKey(ValueKey('home-quick-tile-$label'));
            expect(t.getSize(tile).width, closeTo(48, .01));
            expect(t.getSize(tile).height, closeTo(48, .01));
            final paragraph = t.renderObject<RenderParagraph>(find.text(label));
            expect(paragraph.didExceedMaxLines, isFalse);
            await t.tap(find.text(label));
            await t.pumpAndSettle();
          }
          expect(calls, text);
          expect(
            t.getRect(action).bottom,
            lessThanOrEqualTo(size.$2.height - size.$6 - size.$4),
          );
          if (size.$1 == '390x844' && scene != 'long-labels') {
            final first = t.getRect(
              find.byKey(ValueKey('home-quick-tile-${text.first}')),
            );
            final last = t.getRect(
              find.byKey(ValueKey('home-quick-tile-${text.last}')),
            );
            expect(first.top, closeTo(last.top, .01));
            expect(t.getSize(find.byType(HomeQuickActions)).height, 72);
          }
        }
        await t.pumpWidget(const SizedBox());
        await t.pump();
      });
    }
  }
  for (final scene in ['filled', 'empty-kyc']) {
    testWidgets('$phase integrated Home $scene', (t) async {
      await fontSetup(t);
      final f = HomeHeaderFixture(
        amount: scene == 'empty-kyc' ? '0.00' : '125000.50',
        identity: scene != 'empty-kyc',
      );
      addTearDown(f.cubit.close);
      getIt.registerSingleton<PushService>(f.push);
      addTearDown(() => getIt.reset());
      final key = GlobalKey();
      final router = GoRouter(
        initialLocation: AppRoutes.home,
        routes: [
          GoRoute(
            path: AppRoutes.home,
            builder: (_, _) => phase == 'before'
                ? oldScreen.HomeScreen(cubit: f.cubit)
                : HomeScreen(cubit: f.cubit),
          ),
        ],
      );
      addTearDown(router.dispose);
      await t.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MaterialApp.router(
            theme: BondeTheme.dark(),
            debugShowCheckedModeBanner: false,
            routerConfig: router,
          ),
        ),
      );
      await t.pumpAndSettle();
      await snap(t, key, 'full-$scene-390x844');
      await t.pumpWidget(const SizedBox());
      await t.pump();
    });
  }
}

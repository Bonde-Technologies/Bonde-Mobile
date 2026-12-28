import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/notifications/push_service.dart';
import 'package:bonde/core/services/profile_preferences.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_balance_card.dart';
import 'package:bonde/features/home/presentation/home_screen.dart';
import 'package:bonde/features/home/presentation/widgets/home_balance_card.dart';
import 'package:bonde/features/home/presentation/widgets/home_top_bar.dart';
import 'package:bonde/features/home/presentation/widgets/kyc_banner.dart';
import 'package:bonde/features/home/presentation/widgets/phone_verification_banner.dart';
import 'package:bonde/features/home/presentation/widgets/verification_banner_carousel.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import '../../../entry_audit_test.dart' as fonts;
import '../../../../../../test/helpers/home_header_fakes.dart';
import 'home_top_bar_before.dart' as oldHeader;
import 'kyc_banner_before.dart' as oldKyc;
import 'phone_verification_banner_before.dart' as oldPhone;
import 'verification_banner_carousel_before.dart' as oldCarousel;
import 'home_screen_before.dart' as oldScreen;
import 'home_cubit_before.dart' as oldCubit;

const phase = String.fromEnvironment('PHASE', defaultValue: 'before');
final output =
    '${Directory.current.path}/docs/ui-audit/mobile/segments/18-home-header-balance';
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
    for (final scene in [
      'filled',
      'hidden',
      'empty-kyc',
      'phone',
      'both-reminders',
      'unknown-status',
      'long-name-amount',
      'unavailable',
    ]) {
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
        ProfilePreferences.instance.value = {'hideBalances': scene == 'hidden'};
        addTearDown(() => ProfilePreferences.instance.value = {});
        final key = GlobalKey();
        var taps = 0;
        final long = scene == 'long-name-amount';
        final name = long ? 'Oluwademilade-Chiamaka-Nkiruka' : 'Ada';
        final amount = scene == 'unavailable'
            ? '—'
            : scene == 'empty-kyc'
            ? '₦0.00'
            : long
            ? '₦123,456,789,012,345,678.90'
            : '₦125,000.50';
        final reminders = [
          'empty-kyc',
          'phone',
          'both-reminders',
        ].contains(scene);
        Widget kyc() => phase == 'before'
            ? oldKyc.KycBanner(onAction: () => taps++)
            : KycBanner(onAction: () => taps++);
        Widget phone() => phase == 'before'
            ? oldPhone.PhoneVerificationBanner(
                isPhoneVerified: false,
                onVerifyPressed: () => taps++,
                onSkipPressed: () {},
                onCancelPressed: () {},
              )
            : PhoneVerificationBanner(
                isPhoneVerified: false,
                onVerifyPressed: () => taps++,
                onSkipPressed: () {},
                onCancelPressed: () {},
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
                      constraints: BoxConstraints(
                        maxWidth: phase == 'after' ? 600 : 780,
                      ),
                      child: Builder(
                        builder: (context) => SingleChildScrollView(
                          key: const ValueKey('module-scroll'),
                          padding: EdgeInsets.symmetric(
                            horizontal: phase == 'after' ? 16 : context.dsW(20),
                            vertical: context.dsH(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              phase == 'before'
                                  ? oldHeader.HomeTopBar(
                                      firstName: name,
                                      initials: 'AL',
                                      onProfileTap: () => taps++,
                                      onNotificationsTap: () => taps++,
                                    )
                                  : HomeTopBar(
                                      firstName: name,
                                      initials: 'AL',
                                      onProfileTap: () => taps++,
                                      onNotificationsTap: () => taps++,
                                    ),
                              SizedBox(
                                height: phase == 'after' ? 24 : context.dsH(24),
                              ),
                              phase == 'before'
                                  ? BondeBalanceCard(balance: amount, gain: '')
                                  : HomeBalanceCard(
                                      balance: amount,
                                      active: ![
                                        'empty-kyc',
                                        'unknown-status',
                                        'unavailable',
                                      ].contains(scene),
                                    ),
                              if (reminders) ...[
                                SizedBox(
                                  height: phase == 'after'
                                      ? 16
                                      : context.dsH(24),
                                ),
                                phase == 'before'
                                    ? oldCarousel.VerificationBannerCarousel(
                                        banners: [
                                          if (scene != 'empty-kyc') phone(),
                                          if (scene != 'phone') kyc(),
                                        ],
                                      )
                                    : VerificationBannerCarousel(
                                        banners: [
                                          if (scene != 'empty-kyc') phone(),
                                          if (scene != 'phone') kyc(),
                                        ],
                                      ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        await snap(t, key, '$scene-top-${size.$1}');
        final action = reminders
            ? find.text('Verify').first
            : find.byTooltip(
                scene == 'hidden' ? 'Show balance' : 'Hide balance',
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
          if (size.$1 == '390x844') {
            expect(
              t
                  .getSize(find.byKey(const ValueKey('home-balance-surface')))
                  .width,
              358,
            );
            if (scene == 'filled')
              expect(
                t
                    .getSize(find.byKey(const ValueKey('home-balance-surface')))
                    .height,
                144,
              );
          }
          if (['empty-kyc', 'unknown-status', 'unavailable'].contains(scene))
            expect(find.text('ACTIVE'), findsNothing);
          if (reminders) {
            await t.tap(action);
            await t.pump();
            expect(taps, 1);
          }
          if (scene == 'hidden') {
            expect(find.text(amount), findsNothing);
            await t.tap(action);
            await t.pump();
            expect(find.text(amount), findsOneWidget);
          }
        }
        await t.pumpWidget(const SizedBox());
        await t.pump();
      });
    }
  }
  for (final scene in ['filled', 'empty-kyc', 'loading', 'stale', 'failure']) {
    testWidgets('$phase full-Home $scene', (t) async {
      await fontSetup(t);
      final f = HomeHeaderFixture(
        amount: scene == 'empty-kyc' ? '0.00' : '125000.50',
        identity: scene != 'empty-kyc',
      );
      if (scene == 'loading') f.walletGate = Completer<void>();
      if (scene == 'failure') f.fail = true;
      final old = oldCubit.HomeCubit(f.repository, f.log);
      addTearDown(old.close);
      addTearDown(f.cubit.close);
      getIt.registerSingleton<PushService>(f.push);
      addTearDown(() => getIt.reset());
      final key = GlobalKey();
      final router = GoRouter(
        initialLocation: '/home',
        routes: [
          GoRoute(
            path: '/home',
            builder: (_, _) => phase == 'before'
                ? oldScreen.HomeScreen(cubit: old)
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
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
      if (scene == 'stale') {
        f.fail = true;
        if (phase == 'before') {
          await old.refresh();
        } else {
          await f.cubit.refresh();
        }
        await t.pumpAndSettle();
      }
      await snap(t, key, 'full-$scene-390x844');
      await t.pumpWidget(const SizedBox());
      f.walletGate?.complete();
      await t.pump();
    });
  }
}

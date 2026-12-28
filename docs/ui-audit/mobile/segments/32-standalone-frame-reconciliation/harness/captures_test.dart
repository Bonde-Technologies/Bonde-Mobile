import 'dart:io';
import 'dart:ui' as ui;
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/cards/data/cards_repository.dart';
import 'package:bonde/features/chats/data/chat_models.dart';
import 'package:bonde/features/chats/data/chats_repository.dart';
import 'package:bonde/features/chats/presentation/chat_screen.dart';
import 'package:bonde/features/passcode/data/passcode_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import '../../../../../../test/features/chats/chat_samples.dart';
import '../../../../../../test/features/chats/payment_preview_samples.dart';
import '../../../../../../test/helpers/passcode_entry_fakes.dart';
import '../../../entry_audit_test.dart' as entry;

class Repo extends Mock implements ChatsRepository {}

class Cards extends Mock implements CardsRepository {}

class Passcode extends Mock implements PasscodeRepository {}

class Biometrics extends Mock implements BiometricService {}

Future<void> snap(WidgetTester tester, GlobalKey key, String name) async {
  await tester.runAsync(() async {
    await Future<void>.delayed(const Duration(milliseconds: 40));
  });
  await tester.pump();
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final im = await boundary.toImage(pixelRatio: 1);
    final data = await im.toByteData(format: ui.ImageByteFormat.png);
    File(
      '$out/${tester.view.physicalSize.width.toInt()}x${tester.view.physicalSize.height.toInt()}-${tester.platformDispatcher.textScaleFactor.toStringAsFixed(1)}-k${tester.view.viewInsets.bottom.toInt()}-${name}.png',
    ).writeAsBytesSync(data!.buffer.asUint8List());
    im.dispose();
  });
  expect(tester.takeException(), isNull);
}

void register(CaptureConfig cfg) {
  late Repo repo;
  late EntrySession aiSession;
  setUp(() {
    aiSession = EntrySession(unlocked: true);
  });
  tearDown(() async {
    await aiSession.close();
  });
  setUp(() {
    repo = Repo();
    when(repo.credits).thenAnswer(
      (_) async => {
        'total': 100,
        'spendable': 100,
        'accountPlan': 'FREE',
        'welcomeAllowance': 10,
        'welcome': 10,
        'purchased': 90,
      },
    );
    getIt.registerSingleton<UiFeedbackService>(UiFeedbackService());
  });
  tearDown(() async => getIt.reset());
  Future<GlobalKey> mount(
    WidgetTester tester, {
    List<ChatMessage>? messages,
  }) async {
    await setupCapture(tester, cfg);
    final key = GlobalKey();
    if (messages != null) {
      when(() => repo.messages('chat-1')).thenAnswer((_) async => messages);
    }
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: MaterialApp(
          builder: (_, child) => BlocProvider<SessionCubit>.value(
            value: aiSession.cubit,
            child: child!,
          ),
          debugShowCheckedModeBanner: false,
          theme: BondeTheme.dark(),
          scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
          home: ChatScreen(
            chatId: messages == null ? null : 'chat-1',
            repository: repo,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return key;
  }

  testWidgets('AI multi-result review sheet capture', (tester) async {
    final key = await mount(
      tester,
      messages: [
        user(),
        assistant(
          items: [
            product(),
            product(id: 'item-2', title: 'Alternative headphones'),
          ],
        ),
      ],
    );
    await snap(tester, key, 'ai-multiple-options');
    await tester.ensureVisible(find.text('Review purchase →').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Review purchase →').first);
    await tester.pumpAndSettle();
    expect(find.text('Review purchase'), findsOneWidget);
    await snap(tester, key, 'ai-selected-review');
  });
  for (final mode in ['SUBSCRIPTION']) {
    testWidgets('AI item preview $mode capture', (tester) async {
      final key = await mount(
        tester,
        messages: [
          user(),
          assistant(items: [previewProduct(mode)]),
        ],
      );
      await snap(tester, key, 'ai-${mode.toLowerCase()}-inline');
      await tester.ensureVisible(find.text('Review purchase →').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Review purchase →').first);
      await tester.pumpAndSettle();
      expect(find.text('Review purchase'), findsOneWidget);
      await snap(tester, key, 'streaming-review-top');
      await tester.ensureVisible(find.text('Approve purchase'));
      await tester.pumpAndSettle();
      await snap(tester, key, 'ai-${mode.toLowerCase()}-actions');
    });
  }
  testWidgets('Discovery list and selected details capture', (tester) async {
    const item = <String, dynamic>{
      'title': 'Wireless headphones',
      'merchant': 'Jumia',
      'url': 'https://jumia.com.ng/headphones.html',
      'amount': '25000',
      'currency': 'NGN',
      'description': 'Wireless headphones with noise cancellation.',
      'specifications': {'Battery': '30 hours'},
      'availability': 'InStock',
    };
    final key = await mount(
      tester,
      messages: [
        user(),
        ChatMessage(
          id: 'discovery',
          role: 'ASSISTANT',
          text:
              'Here are the sourced options. Review the details before visiting the merchant.',
          createdAt: DateTime(2026, 10, 15, 10),
          discoveries: [
            item,
            {
              ...item,
              'title': 'Portable speaker',
              'url': 'https://jumia.com.ng/speaker.html',
              'description': 'Portable speaker with wireless audio.',
              'specifications': {'Battery': '12 hours'},
            },
          ],
        ),
      ],
    );
    await snap(tester, key, 'discovery-list');
    if (const bool.fromEnvironment('AFTER')) {
      await tester.ensureVisible(find.text('Portable speaker'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Portable speaker'));
      await tester.pumpAndSettle();
      expect(find.text('Battery: 12 hours'), findsOneWidget);
      await snap(tester, key, 'discovery-selected-details');
    }
  });
}

const phase = String.fromEnvironment('PHASE', defaultValue: 'before');
const out =
    'docs/ui-audit/mobile/segments/32-standalone-frame-reconciliation/$phase';

class CaptureConfig {
  const CaptureConfig(
    this.name,
    this.size, {
    this.scale = 1,
    this.top = 24,
    this.bottom = 24,
    this.side = 0,
    this.keyboard = 0,
  });
  final String name;
  final Size size;
  final double scale, top, bottom, side, keyboard;
}

const configs = [
  CaptureConfig('390', Size(390, 844), top: 47, bottom: 34),
  CaptureConfig('320', Size(320, 568), top: 20, bottom: 0),
  CaptureConfig('360150', Size(360, 640), scale: 1.5),
  CaptureConfig('414', Size(414, 896), top: 44, bottom: 34),
  CaptureConfig('430200', Size(430, 932), scale: 2, top: 59, bottom: 34),
  CaptureConfig('landscape', Size(568, 320), top: 0),
  CaptureConfig('foldable', Size(600, 960), scale: 1.5),
  CaptureConfig('320200', Size(320, 568), scale: 2, top: 20, bottom: 0),
  CaptureConfig('notched', Size(844, 390), top: 0, bottom: 21, side: 44),
  CaptureConfig(
    'notched200',
    Size(844, 390),
    scale: 2,
    top: 0,
    bottom: 21,
    side: 44,
  ),
  CaptureConfig('keyboard', Size(390, 844), top: 47, bottom: 34, keyboard: 300),
];
Future<void> setupCapture(WidgetTester t, CaptureConfig cfg) async {
  await entry.setup(t);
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
  t.view.physicalSize = cfg.size;
  t.view.padding = FakeViewPadding(
    top: cfg.top,
    bottom: cfg.bottom,
    left: cfg.side,
    right: cfg.side,
  );
  t.view.viewInsets = FakeViewPadding(bottom: cfg.keyboard);
  t.platformDispatcher.textScaleFactorTestValue = cfg.scale;
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
}

void main() {
  WidgetController.hitTestWarningShouldBeFatal = true;
  for (final cfg in configs) {
    group(cfg.name, () => register(cfg));
  }
}

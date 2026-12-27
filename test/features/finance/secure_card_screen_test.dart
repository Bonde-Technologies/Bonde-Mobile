import 'dart:async';

import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/cards/presentation/cards_action_owner.dart';
import 'package:bonde/features/finance/secure_card_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import '../../helpers/passcode_entry_fakes.dart';

class TestWebViewPlatform extends WebViewPlatform {
  late TestController controller;
  int creations = 0;
  late TestNavigation navigation;
  bool autoFinish = true, failLoad = false;
  Completer<void>? setupGate;
  String label = 'Protected provider frame';
  JavaScriptChannelParams? channel;
  @override
  PlatformWebViewController createPlatformWebViewController(
    PlatformWebViewControllerCreationParams params,
  ) {
    creations++;
    return controller = TestController(params, this);
  }

  @override
  PlatformWebViewWidget createPlatformWebViewWidget(
    PlatformWebViewWidgetCreationParams params,
  ) => TestWebView(params);
  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(
    PlatformNavigationDelegateCreationParams params,
  ) => navigation = TestNavigation(params);
}

class TestController extends PlatformWebViewController {
  TestController(super.params, this.platform) : super.implementation();
  final TestWebViewPlatform platform;
  String? html;
  int loads = 0;
  final cleared = Completer<void>();
  int clearCalls = 0;
  String? origin;
  @override
  Future<void> setJavaScriptMode(JavaScriptMode mode) async {
    await platform.setupGate?.future;
  }

  @override
  Future<void> addJavaScriptChannel(JavaScriptChannelParams params) async {
    platform.channel = params;
  }

  @override
  Future<void> setBackgroundColor(Color color) async {}
  @override
  Future<void> setPlatformNavigationDelegate(
    PlatformNavigationDelegate delegate,
  ) async {}
  @override
  Future<void> loadHtmlString(String html, {String? baseUrl}) async {
    loads++;
    this.html = html;
    origin = baseUrl;
    if (platform.failLoad) throw StateError('Synthetic initialization failure');
    if (platform.autoFinish) {
      platform.navigation.pageFinished?.call(baseUrl ?? 'about:blank');
    }
  }

  @override
  Future<void> runJavaScript(String script) {
    expect(script, 'document.body.replaceChildren()');
    clearCalls++;
    return cleared.future;
  }

  @override
  Future<void> clearCache() async {}
  @override
  Future<void> clearLocalStorage() async {}
}

class TestNavigation extends PlatformNavigationDelegate {
  TestNavigation(super.params) : super.implementation();
  PageEventCallback? pageFinished;
  WebResourceErrorCallback? resourceError;
  NavigationRequestCallback? request;
  @override
  Future<void> setOnPageFinished(PageEventCallback callback) async {
    pageFinished = callback;
  }

  @override
  Future<void> setOnNavigationRequest(
    NavigationRequestCallback callback,
  ) async {
    request = callback;
  }

  @override
  Future<void> setOnWebResourceError(WebResourceErrorCallback callback) async {
    resourceError = callback;
  }
}

class TestWebView extends PlatformWebViewWidget {
  TestWebView(super.params) : super.implementation();
  @override
  Widget build(BuildContext context) => Container(
    color: const Color(0xFF202023),
    alignment: Alignment.center,
    padding: const EdgeInsets.all(16),
    child: Text(
      (WebViewPlatform.instance as TestWebViewPlatform).label,
      textAlign: TextAlign.center,
    ),
  );
}

void main() {
  late EntrySession session;
  setUp(() => session = EntrySession(unlocked: true));
  tearDown(() async => session.close());
  late TestWebViewPlatform platform;
  setUp(() {
    platform = TestWebViewPlatform();
    WebViewPlatform.instance = platform;
  });
  Future<void> open(WidgetTester tester, {DateTime? deadline}) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) => BlocProvider<SessionCubit>.value(
          value: session.cubit,
          child: child!,
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => SecureCardScreen(
                    expiresAt: deadline,
                    session: const {'token': 'fixture', 'cardId': 'fixture'},
                    production: false,
                    baseUrl: 'https://api.usebonde.com',
                  ),
                ),
              ),
              child: const Text('Open card'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open card'));
    await tester.pumpAndSettle();
    expect(find.text('Protected provider frame'), findsOneWidget);
    expect(platform.controller.origin, 'https://api.usebonde.com');
  }

  for (final id in ['replacement-account', 'entry-test']) {
    testWidgets('session replacement hides native fields: $id', (tester) async {
      await open(tester);
      session.replace(id: id);
      await tester.pump();
      expect(platform.controller.clearCalls, 1);
      expect(find.text('Protected provider frame'), findsNothing);
      platform.controller.cleared.complete();
      await tester.pumpAndSettle();
      expect(find.text('Open card'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('cover hides fields and removes only the secure route', (
    tester,
  ) async {
    await open(tester);
    final context = tester.element(find.byType(SecureCardScreen));
    unawaited(
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => const Scaffold(body: Text('Other route')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(platform.controller.clearCalls, 1);
    platform.controller.cleared.complete();
    await tester.pumpAndSettle();
    expect(find.text('Other route'), findsOneWidget);
    expect(find.byType(SecureCardScreen), findsNothing);
    Navigator.of(tester.element(find.text('Other route'))).pop();
    await tester.pumpAndSettle();
    expect(find.text('Open card'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'expiry conceals fields and waits for native clearing before closing',
    (tester) async {
      await open(tester);
      await tester.pump(const Duration(seconds: 90));
      await tester.pump();
      expect(find.text('Protected provider frame'), findsNothing);
      expect(find.text('Card details hidden.'), findsOneWidget);
      expect(
        find.text('Protected provider frame', skipOffstage: false),
        findsOneWidget,
      );
      expect(find.text('Open card'), findsNothing);
      expect(platform.controller.clearCalls, 1);
      platform.controller.cleared.complete();
      await tester.pumpAndSettle();
      expect(find.text('Open card'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'repeated background events clear once and do not pop the underlying route',
    (tester) async {
      await open(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(platform.controller.clearCalls, 1);
      expect(find.text('Protected provider frame'), findsNothing);
      platform.controller.cleared.complete();
      await tester.pumpAndSettle();
      expect(find.text('Open card'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'system Back clears the native fields before removing the route',
    (tester) async {
      await open(tester);
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(platform.controller.clearCalls, 1);
      expect(find.text('Protected provider frame'), findsNothing);
      expect(find.text('Card details hidden.'), findsOneWidget);
      platform.controller.cleared.complete();
      await tester.pumpAndSettle();
      expect(find.text('Open card'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'an unresponsive native clear cannot leave the view open indefinitely',
    (tester) async {
      await open(tester);
      await tester.pump(const Duration(seconds: 90));
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.text('Protected provider frame'), findsNothing);
      expect(find.text('Open card'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('loading has feedback and return while provider is pending', (
    tester,
  ) async {
    platform.autoFinish = false;
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) => BlocProvider<SessionCubit>.value(
          value: session.cubit,
          child: child!,
        ),
        home: const SecureCardScreen(
          session: {'token': 'fixture', 'cardId': 'fixture'},
          production: false,
          baseUrl: 'https://api.usebonde.com',
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Opening secure card view'), findsOneWidget);
    expect(find.text('Protected provider frame'), findsNothing);
    expect(find.text('Back to Card Details'), findsOneWidget);
  });
  testWidgets(
    'initialization failure has explicit recovery without uncaught error',
    (tester) async {
      platform.failLoad = true;
      await tester.pumpWidget(
        MaterialApp(
          builder: (_, child) => BlocProvider<SessionCubit>.value(
            value: session.cubit,
            child: child!,
          ),
          home: const SecureCardScreen(
            session: {'token': 'fixture', 'cardId': 'fixture'},
            production: false,
            baseUrl: 'https://api.usebonde.com',
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Secure view unavailable'), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(platform.controller.loads, 1);
      platform.controller.cleared.complete();
      await tester.pump();
    },
  );
  testWidgets(
    'subframe failure conceals provider content and requires new session',
    (tester) async {
      await open(tester);
      platform.navigation.resourceError!(
        const WebResourceError(
          errorCode: -1,
          description: 'synthetic provider failure',
          isForMainFrame: false,
        ),
      );
      await tester.pump();
      expect(find.text('Protected provider frame'), findsNothing);
      expect(find.text('Secure view unavailable'), findsOneWidget);
      expect(platform.controller.clearCalls, 1);
      platform.controller.cleared.complete();
    },
  );
  testWidgets('host load timeout offers return without replaying the token', (
    tester,
  ) async {
    platform.autoFinish = false;
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) => BlocProvider<SessionCubit>.value(
          value: session.cubit,
          child: child!,
        ),
        home: const SecureCardScreen(
          session: {'token': 'fixture', 'cardId': 'fixture'},
          production: false,
          baseUrl: 'https://api.usebonde.com',
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(seconds: 21));
    expect(find.text('Secure view unavailable'), findsOneWidget);
    expect(platform.controller.loads, 1);
    platform.controller.cleared.complete();
  });
  testWidgets('late page completion cannot restore a failed provider view', (
    tester,
  ) async {
    await open(tester);
    platform.navigation.resourceError!(
      const WebResourceError(
        errorCode: -1,
        description: 'synthetic',
        isForMainFrame: false,
      ),
    );
    await tester.pump();
    platform.navigation.pageFinished!('https://api.usebonde.com');
    await tester.pump();
    expect(find.text('Protected provider frame'), findsNothing);
    platform.controller.cleared.complete();
  });
  testWidgets(
    'provider script failure only reports a non-sensitive failure flag',
    (tester) async {
      await open(tester);
      platform.channel!.onMessageReceived(
        const JavaScriptMessage(message: 'failed'),
      );
      await tester.pump();
      expect(find.text('Secure view unavailable'), findsOneWidget);
      expect(find.text('Protected provider frame'), findsNothing);
      platform.controller.cleared.complete();
    },
  );
  testWidgets('back during initialization prevents a late token load', (
    tester,
  ) async {
    final gate = platform.setupGate = Completer<void>();
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) => BlocProvider<SessionCubit>.value(
          value: session.cubit,
          child: child!,
        ),
        home: Builder(
          builder: (ctx) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(ctx).push<void>(
                MaterialPageRoute(
                  builder: (_) => const SecureCardScreen(
                    session: {'token': 'fixture', 'cardId': 'fixture'},
                    production: false,
                    baseUrl: 'https://api.usebonde.com',
                  ),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.binding.handlePopRoute();
    await tester.pump();
    gate.complete();
    platform.controller.cleared.complete();
    await tester.pumpAndSettle();
    expect(platform.controller.loads, 0);
    expect(find.text('Open'), findsOneWidget);
  });
  test('malformed or mismatched display response is rejected', () {
    for (final value in <Map<String, dynamic>>[
      {},
      {'token': null, 'cardId': 'id'},
      {'token': 'token', 'cardId': ''},
      {'token': '  ', 'cardId': 'id'},
    ]) {
      expect(validSecureCardSession(Map<String, dynamic>.from(value)), isFalse);
    }
    expect(
      validSecureCardSession({
        'token': 'fixture',
        'cardId': 'wrong',
      }, expectedCardId: 'right'),
      isFalse,
    );
  });
  testWidgets('queued destination cannot adopt a replacement opening session', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) => BlocProvider<SessionCubit>.value(
          value: session.cubit,
          child: child!,
        ),
        home: Builder(
          builder: (ctx) {
            final lease = CardsSessionLease(ctx);
            session.revision++;
            return SecureCardScreen(
              session: const {'token': 'fixture', 'cardId': 'fixture'},
              production: false,
              baseUrl: 'https://api.usebonde.com',
              openingLease: lease,
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(platform.creations, 0);
    expect(find.text('Secure view unavailable'), findsOneWidget);
  });
  testWidgets('request deadline limits both native and document exposure', (
    tester,
  ) async {
    await open(
      tester,
      deadline: DateTime.now().add(const Duration(seconds: 2)),
    );
    final ms = int.parse(
      RegExp(
        r'setTimeout\(hideFields,(\d+)\)',
      ).firstMatch(platform.controller.html!)!.group(1)!,
    );
    expect(ms, lessThanOrEqualTo(2000));
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Protected provider frame'), findsNothing);
    platform.controller.cleared.complete();
    await tester.pumpAndSettle();
    expect(find.text('Open card'), findsOneWidget);
  });
  testWidgets(
    'root overlay conceals an inner secure display without popping the overlay',
    (tester) async {
      final root = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: root,
          builder: (_, child) => BlocProvider<SessionCubit>.value(
            value: session.cubit,
            child: child!,
          ),
          home: Navigator(
            onGenerateRoute: (_) => MaterialPageRoute<void>(
              builder: (ctx) => Scaffold(
                body: TextButton(
                  onPressed: () => Navigator.of(ctx).push<void>(
                    MaterialPageRoute(
                      builder: (_) => const SecureCardScreen(
                        session: {'token': 'fixture', 'cardId': 'fixture'},
                        production: false,
                        baseUrl: 'https://api.usebonde.com',
                      ),
                    ),
                  ),
                  child: const Text('Inner open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Inner open'));
      await tester.pumpAndSettle();
      unawaited(
        root.currentState!.push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('Root overlay')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(platform.controller.clearCalls, 1);
      platform.controller.cleared.complete();
      await tester.pumpAndSettle();
      expect(find.text('Root overlay'), findsOneWidget);
      expect(find.byType(SecureCardScreen), findsNothing);
      root.currentState!.pop();
      await tester.pumpAndSettle();
      expect(find.text('Inner open'), findsOneWidget);
    },
  );
  testWidgets('root hidden view has a working Cards destination', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/secure-fixture',
      routes: [
        GoRoute(
          path: '/secure-fixture',
          builder: (_, _) => const SecureCardScreen(
            session: {'token': 'fixture', 'cardId': 'fixture'},
            production: false,
            baseUrl: 'https://api.usebonde.com',
          ),
        ),
        GoRoute(
          path: AppRoutes.cards,
          builder: (_, _) => const Scaffold(body: Text('Cards destination')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        builder: (_, child) => BlocProvider<SessionCubit>.value(
          value: session.cubit,
          child: child!,
        ),
      ),
    );
    await tester.pumpAndSettle();
    platform.controller.cleared.complete();
    await tester.pump(const Duration(seconds: 90));
    await tester.pumpAndSettle();
    expect(find.text('Card details hidden.'), findsOneWidget);
    await tester.tap(find.text('Back to Cards'));
    await tester.pumpAndSettle();
    expect(find.text('Cards destination'), findsOneWidget);
  });
}

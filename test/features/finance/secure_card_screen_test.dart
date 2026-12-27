import 'dart:async';

import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/finance/secure_card_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import '../../helpers/passcode_entry_fakes.dart';

class TestWebViewPlatform extends WebViewPlatform {
  late TestController controller;
  @override
  PlatformWebViewController createPlatformWebViewController(
    PlatformWebViewControllerCreationParams params,
  ) => controller = TestController(params);
  @override
  PlatformWebViewWidget createPlatformWebViewWidget(
    PlatformWebViewWidgetCreationParams params,
  ) => TestWebView(params);
  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(
    PlatformNavigationDelegateCreationParams params,
  ) => TestNavigation(params);
}

class TestController extends PlatformWebViewController {
  TestController(super.params) : super.implementation();
  final cleared = Completer<void>();
  int clearCalls = 0;
  String? origin;
  @override
  Future<void> setJavaScriptMode(JavaScriptMode mode) async {}
  @override
  Future<void> setBackgroundColor(Color color) async {}
  @override
  Future<void> setPlatformNavigationDelegate(
    PlatformNavigationDelegate delegate,
  ) async {}
  @override
  Future<void> loadHtmlString(String html, {String? baseUrl}) async {
    origin = baseUrl;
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
  @override
  Future<void> setOnNavigationRequest(
    NavigationRequestCallback callback,
  ) async {}
  @override
  Future<void> setOnWebResourceError(WebResourceErrorCallback callback) async {}
}

class TestWebView extends PlatformWebViewWidget {
  TestWebView(super.params) : super.implementation();
  @override
  Widget build(BuildContext context) => const Text('Protected provider frame');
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
  Future<void> open(WidgetTester tester) async {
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
                  builder: (_) => const SecureCardScreen(
                    session: {'token': 'fixture', 'cardId': 'fixture'},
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
}

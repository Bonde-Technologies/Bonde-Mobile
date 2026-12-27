import 'dart:async';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';
import '../features/finance/secure_card_screen_test.dart' as secure;

class CheckoutWebView extends secure.TestWebViewPlatform {
  bool failSetup = false;
  int wipes = 0;
  final urls = <Uri>[];
  @override
  PlatformWebViewController createPlatformWebViewController(
    PlatformWebViewControllerCreationParams params,
  ) {
    creations++;
    return controller = CheckoutController(params, this);
  }

  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(
    PlatformNavigationDelegateCreationParams params,
  ) => navigation = CheckoutNavigation(params);
}

class CheckoutController extends secure.TestController {
  CheckoutController(super.params, CheckoutWebView super.platform);
  CheckoutWebView get fixture => platform as CheckoutWebView;
  @override
  Future<void> setJavaScriptMode(JavaScriptMode mode) async {
    await fixture.setupGate?.future;
    if (fixture.failSetup) throw StateError('Synthetic platform setup failure');
  }

  @override
  Future<void> loadRequest(LoadRequestParams params) async {
    fixture.urls.add(params.uri);
    if (params.uri.toString() == 'about:blank') return;
    if (fixture.failLoad) throw StateError('Synthetic navigation failure');
    if (fixture.autoFinish) {
      fixture.navigation.pageFinished?.call(params.uri.toString());
    }
  }

  @override
  Future<void> runJavaScript(String script) async {
    fixture.wipes++;
  }
}

class CheckoutNavigation extends secure.TestNavigation {
  CheckoutNavigation(super.params);
  @override
  Future<void> setOnProgress(ProgressCallback callback) async {}
}

const checkoutData = <String, dynamic>{
  'provider': 'flutterwave',
  'authorizationUrl': 'https://checkout.flutterwave.com/v3/hosted/synthetic',
  'environment': 'test',
};

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../core/widgets/bonde_button.dart';
import '../../../core/widgets/bonde_scaffold.dart';
import '../../../core/widgets/bonde_screen_background.dart';
import '../../approvals/presentation/approval_action_owner.dart';

Uri flutterwaveCheckoutUrl(Map<String, dynamic> checkout) {
  final uri = Uri.tryParse('${checkout['authorizationUrl']}');
  if (uri == null ||
      uri.scheme != 'https' ||
      !(uri.host == 'checkout.flutterwave.com' ||
          (checkout['environment'] == 'test' &&
              uri.host == 'checkout-v2.dev-flutterwave.com')) ||
      uri.userInfo.isNotEmpty ||
      uri.hasPort ||
      uri.path == '/' ||
      uri.path.isEmpty) {
    throw const FormatException('Invalid Flutterwave checkout destination.');
  }
  return uri;
}

class HostedCheckoutScreen extends StatefulWidget {
  const HostedCheckoutScreen({
    super.key,
    required this.checkout,
    required this.returnHost,
    this.openingLease,
  });
  final Map<String, dynamic> checkout;
  final String returnHost;
  final ApprovalSessionLease? openingLease;
  @override
  State<HostedCheckoutScreen> createState() => _HostedCheckoutScreenState();
}

class _HostedCheckoutScreenState extends State<HostedCheckoutScreen>
    with WidgetsBindingObserver {
  ApprovalSessionLease? lease;
  StreamSubscription<dynamic>? subscription;
  WebViewController? _controller;
  final _routes = <ModalRoute<dynamic>>[];
  final _animations = <Animation<double>>[];
  Timer? _deadline;
  bool retired = false;
  String? _error;
  int _progress = 0;

  bool get usable => mounted && !retired && lease?.active == true;

  Future<void> conceal(WebViewController? controller) async {
    if (controller == null) return;
    try {
      await controller
          .runJavaScript('window.stop()')
          .timeout(const Duration(seconds: 2));
    } catch (_) {}
    try {
      await controller
          .runJavaScript('document.body.replaceChildren()')
          .timeout(const Duration(seconds: 2));
    } catch (_) {}
    try {
      await controller
          .loadRequest(Uri.parse('about:blank'))
          .timeout(const Duration(seconds: 2));
    } catch (_) {}
  }

  void retire() {
    if (!mounted || retired) return;
    _deadline?.cancel();
    final controller = _controller;
    setState(() {
      retired = true;
      _controller = null;
    });
    unawaited(conceal(controller));
  }

  void observeCover() {
    if (_routes.any((route) => !route.isCurrent) ||
        _animations.any((animation) => animation.value > 0)) {
      retire();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_routes.isNotEmpty) return;
    void include(ModalRoute<dynamic>? route) {
      if (route != null && !_routes.contains(route)) _routes.add(route);
    }

    include(ModalRoute.of(context));
    NavigatorState? navigator = Navigator.maybeOf(context);
    while (navigator != null) {
      include(ModalRoute.of(navigator.context));
      navigator = navigator.context.findAncestorStateOfType<NavigatorState>();
    }
    for (final route in _routes) {
      final animation = route.secondaryAnimation;
      if (animation != null) {
        _animations.add(animation);
        animation.addListener(observeCover);
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if ([
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.detached,
    ].contains(state)) {
      retire();
    }
  }

  @override
  void dispose() {
    _deadline?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    for (final animation in _animations) {
      animation.removeListener(observeCover);
    }
    subscription?.cancel();
    final controller = _controller;
    _controller = null;
    unawaited(conceal(controller));
    super.dispose();
  }

  void fail() {
    if (!usable) return;
    _deadline?.cancel();
    final controller = _controller;
    setState(() {
      _error =
          'Checkout could not load. Return to your purchase to check its status before paying again.';
      _controller = null;
    });
    unawaited(conceal(controller));
  }

  @override
  void initState() {
    super.initState();
    // Invalid provider configuration never reaches native WebView setup.
    try {
      if (widget.checkout['provider'] != 'flutterwave') {
        throw const FormatException('Unsupported payment provider.');
      }
      flutterwaveCheckoutUrl(widget.checkout);
    } on FormatException catch (error) {
      _error = error.message;
      return;
    }
    lease = widget.openingLease ?? ApprovalSessionLease(context);
    if (!lease!.active) {
      retired = true;
      return;
    }
    WidgetsBinding.instance.addObserver(this);
    subscription = lease!.changes?.listen((_) {
      if (!lease!.active) retire();
    });
    _deadline = Timer(const Duration(seconds: 30), fail);
    unawaited(initialize());
  }

  Future<void> initialize() async {
    WebViewController? controller;
    try {
      if (widget.checkout['provider'] != 'flutterwave') {
        throw const FormatException('Unsupported payment provider.');
      }
      final url = flutterwaveCheckoutUrl(widget.checkout);
      controller = WebViewController();
      _controller = controller;
      await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      if (!usable || _error != null) {
        await conceal(controller);
        return;
      }
      await controller.setNavigationDelegate(
        NavigationDelegate(
          onProgress: (progress) {
            if (usable && _error == null) setState(() => _progress = progress);
          },
          onPageFinished: (_) {
            if (!usable || _error != null) return;
            _deadline?.cancel();
            setState(() => _progress = 100);
          },
          onNavigationRequest: (request) {
            final target = Uri.tryParse(request.url);
            if (!usable ||
                _error != null ||
                target == null ||
                target.userInfo.isNotEmpty) {
              return NavigationDecision.prevent;
            }
            if (target.scheme == 'about' && target.path == 'blank') {
              return NavigationDecision.navigate;
            }
            if (target.scheme != 'https' || target.hasPort) {
              return NavigationDecision.prevent;
            }
            if (target.host == widget.returnHost &&
                target.path == '/api/billing/checkout/return') {
              if (ModalRoute.of(context)?.isCurrent == true) {
                Navigator.pop(context);
              }
              return NavigationDecision.prevent;
            }
            return target.host == 'checkout.flutterwave.com' ||
                    target.host == url.host
                ? NavigationDecision.navigate
                : NavigationDecision.prevent;
          },
          onWebResourceError: (error) {
            if (error.isForMainFrame == true) fail();
          },
        ),
      );
      if (!usable || _error != null) {
        await conceal(controller);
        return;
      }
      await controller.loadRequest(url);
      if (!usable || _error != null) {
        await conceal(controller);
        return;
      }
      setState(() {});
    } catch (_) {
      if (usable) {
        fail();
      } else {
        await conceal(controller);
      }
    }
  }

  @override
  Widget build(BuildContext context) => BondeScaffold(
    title: 'Bank transfer',
    titleStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
    background: Theme.of(context).brightness == Brightness.dark
        ? const BondeSolidBackground(color: Color(0xFF141313))
        : null,
    body: retired || _error != null
        ? SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    retired
                        ? 'Checkout was interrupted. Return to your purchase and check its status before paying again.'
                        : _error!,
                  ),
                  const SizedBox(height: 24),
                  BondeButton.primary(
                    onPressed: () {
                      if (ModalRoute.of(context)?.isCurrent == true &&
                          Navigator.canPop(context)) {
                        Navigator.pop(context);
                      }
                    },
                    label: 'Return to purchase',
                  ),
                ],
              ),
            ),
          )
        : Column(
            children: [
              if (_progress < 100)
                LinearProgressIndicator(
                  value: _progress == 0 ? null : _progress / 100,
                ),
              if (_controller != null)
                Expanded(child: WebViewWidget(controller: _controller!)),
            ],
          ),
  );
}

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'package:bonde/core/widgets/bonde_screen_background.dart';
import 'package:bonde/features/approvals/presentation/approval_action_owner.dart';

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
  });
  final Map<String, dynamic> checkout;
  final String returnHost;
  @override
  State<HostedCheckoutScreen> createState() => _HostedCheckoutScreenState();
}

class _HostedCheckoutScreenState extends State<HostedCheckoutScreen>
    with WidgetsBindingObserver {
  ApprovalSessionLease? lease;
  StreamSubscription<dynamic>? subscription;
  bool retired = false;
  void retire() {
    if (!mounted || retired) return;
    setState(() {
      retired = true;
      _controller = null;
    });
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
    WidgetsBinding.instance.removeObserver(this);
    subscription?.cancel();
    _controller = null;
    super.dispose();
  }

  WebViewController? _controller;
  String? _error;
  int _progress = 0;
  @override
  void initState() {
    super.initState();
    Uri flutterwaveUrl;
    try {
      if (widget.checkout['provider'] != 'flutterwave') {
        throw const FormatException('Unsupported payment provider.');
      }
      flutterwaveUrl = flutterwaveCheckoutUrl(widget.checkout);
    } on FormatException catch (error) {
      _error = error.message;
      return;
    }
    lease = ApprovalSessionLease(context);
    if (!lease!.active) {
      retired = true;
      return;
    }
    WidgetsBinding.instance.addObserver(this);
    subscription = lease!.changes?.listen((_) {
      if (!lease!.active) retire();
    });
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (p) {
            if (mounted) setState(() => _progress = p);
          },
          onNavigationRequest: (request) {
            final target = Uri.tryParse(request.url);
            if (retired ||
                lease?.active != true ||
                target == null ||
                target.userInfo.isNotEmpty) {
              return NavigationDecision.prevent;
            }
            if (target.scheme == 'about' && target.path == 'blank') {
              return NavigationDecision.navigate;
            }
            if (target.scheme != 'https') return NavigationDecision.prevent;
            if (target.host == widget.returnHost &&
                target.path == '/api/billing/checkout/return') {
              if (mounted && ModalRoute.of(context)?.isCurrent == true) {
                Navigator.pop(context);
              }
              return NavigationDecision.prevent;
            }
            return (target.host == 'checkout.flutterwave.com' ||
                        target.host == flutterwaveUrl.host) &&
                    !target.hasPort
                ? NavigationDecision.navigate
                : NavigationDecision.prevent;
          },
          onWebResourceError: (error) {
            if (error.isForMainFrame == true && mounted) {
              setState(
                () => _error =
                    'Checkout could not load. Return to your purchase to check its status.',
              );
            }
          },
        ),
      );
    _controller!.loadRequest(flutterwaveUrl);
  }

  @override
  Widget build(BuildContext context) => BondeScaffold(
    title: 'Bank transfer',
    titleStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
    background: Theme.of(context).brightness == Brightness.dark
        ? const BondeSolidBackground(color: Color(0xFF141313))
        : null,
    body: retired
        ? const SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Checkout was interrupted. Return to your purchase and check its status before paying again.',
              ),
            ),
          )
        : _error != null
        ? Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(_error!),
            ),
          )
        : Column(
            children: [
              if (_progress < 100)
                LinearProgressIndicator(value: _progress / 100),
              Expanded(child: WebViewWidget(controller: _controller!)),
            ],
          ),
  );
}

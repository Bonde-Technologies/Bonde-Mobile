import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

Uri paystackCheckoutUrl(Map<String, dynamic> checkout) {
  final uri = Uri.tryParse('${checkout['authorizationUrl']}');
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.host != 'checkout.paystack.com' ||
      uri.userInfo.isNotEmpty ||
      uri.hasPort ||
      uri.path == '/' ||
      uri.path.isEmpty) {
    throw const FormatException('Invalid Paystack checkout destination.');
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

class _HostedCheckoutScreenState extends State<HostedCheckoutScreen> {
  WebViewController? _controller;
  String? _error;
  int _progress = 0;
  @override
  void initState() {
    super.initState();
    Uri paystackUrl;
    try {
      if (widget.checkout['provider'] != 'paystack') {
        throw const FormatException('Unsupported payment provider.');
      }
      paystackUrl = paystackCheckoutUrl(widget.checkout);
    } on FormatException catch (error) {
      _error = error.message;
      return;
    }
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (p) {
            if (mounted) setState(() => _progress = p);
          },
          onNavigationRequest: (request) {
            final target = Uri.tryParse(request.url);
            if (target == null || target.userInfo.isNotEmpty) {
              return NavigationDecision.prevent;
            }
            if (target.scheme == 'about' && target.path == 'blank') {
              return NavigationDecision.navigate;
            }
            if (target.scheme != 'https') return NavigationDecision.prevent;
            if (target.host == widget.returnHost &&
                target.path == '/api/billing/checkout/return') {
              if (mounted) Navigator.pop(context);
              return NavigationDecision.prevent;
            }
            return target.host == 'checkout.paystack.com' && !target.hasPort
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
    _controller!.loadRequest(paystackUrl);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Bank transfer')),
    body: _error != null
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

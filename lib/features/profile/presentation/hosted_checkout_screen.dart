import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Public provider parameters only: never a Bonde bearer token or banking secret.
String safeHavenCheckoutHtml(Map<String, dynamic> checkout, String returnHost) {
  final target = Uri.tryParse('${checkout['redirectUrl']}');
  final callback = Uri.tryParse('${checkout['webhookUrl']}');
  final customer = checkout['customer'];
  final settlement = checkout['settlementAccount'];
  final environment = checkout['environment'];
  final amount = checkout['amount'];
  bool ownUrl(Uri? uri, String path) =>
      uri != null &&
      uri.scheme == 'https' &&
      uri.host == returnHost &&
      uri.userInfo.isEmpty &&
      uri.path == path &&
      !uri.hasQuery &&
      !uri.hasFragment;
  if (!ownUrl(target, '/api/billing/checkout/return') ||
      !ownUrl(callback, '/api/billing/webhooks/safe-haven') ||
      !['sandbox', 'production'].contains(environment) ||
      checkout['clientId'] is! String ||
      (checkout['clientId'] as String).isEmpty ||
      !RegExp(
        r'^bonde-billing-[a-f0-9-]{36}$',
      ).hasMatch('${checkout['referenceCode']}') ||
      checkout['currency'] != 'NGN' ||
      amount is! num ||
      !amount.isFinite ||
      amount < 100 ||
      customer is! Map ||
      ['firstName', 'lastName', 'emailAddress', 'phoneNumber'].any(
        (key) => customer[key] is! String || (customer[key] as String).isEmpty,
      ) ||
      settlement is! Map ||
      !RegExp(r'^\d{10}$').hasMatch('${settlement['accountNumber']}') ||
      settlement['bankCode'] !=
          (environment == 'sandbox' ? '999240' : '090286') ||
      checkout['feeBearer'] != 'account') {
    throw const FormatException('Invalid Safe Haven checkout configuration.');
  }
  final options = <String, dynamic>{
    for (final key in [
      'environment',
      'clientId',
      'referenceCode',
      'currency',
      'amount',
      'feeBearer',
      'redirectUrl',
      'webhookUrl',
    ])
      key: checkout[key],
    'customer': {
      for (final key in [
        'firstName',
        'lastName',
        'emailAddress',
        'phoneNumber',
      ])
        key: customer[key],
    },
    'settlementAccount': {
      'bankCode': settlement['bankCode'],
      'accountNumber': settlement['accountNumber'],
    },
  };
  final encoded = jsonEncode(options)
      .replaceAll('<', r'\u003c')
      .replaceAll('\u2028', r'\u2028')
      .replaceAll('\u2029', r'\u2029');
  return '''<!doctype html><html><head><meta name="viewport" content="width=device-width, initial-scale=1">
<meta http-equiv="Content-Security-Policy" content="default-src 'none'; script-src https://checkout.safehavenmfb.com 'nonce-bonde-checkout'; frame-src https://checkout.safehavenmfb.com; style-src 'unsafe-inline'; connect-src https://checkout.safehavenmfb.com https://api.safehavenmfb.com https://api.sandbox.safehavenmfb.com">
<title>Safe Haven bank transfer</title></head><body>
<p>Transfer using the details provided by Safe Haven. Your purchase activates after payment verification.</p>
<button id="pay">Show bank-transfer details</button><p id="error" role="alert"></p>
<script src="https://checkout.safehavenmfb.com/assets/checkout.min.js"></script>
<script nonce="bonde-checkout">
const options = $encoded;
const finish = () => { window.location.href = options.redirectUrl; };
options.callback = finish; options.onClose = finish;
const launch = () => { try { SafeHavenCheckout(options); } catch (_) { document.getElementById('error').textContent = 'Checkout could not load. Return to your purchase to check its status.'; } };
document.getElementById('pay').addEventListener('click', launch); launch();
</script></body></html>''';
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
    String html;
    try {
      html = safeHavenCheckoutHtml(widget.checkout, widget.returnHost);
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
            return target.host == 'checkout.safehavenmfb.com'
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
      )
      ..loadHtmlString(html, baseUrl: 'https://checkout.safehavenmfb.com/');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Safe Haven bank transfer')),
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

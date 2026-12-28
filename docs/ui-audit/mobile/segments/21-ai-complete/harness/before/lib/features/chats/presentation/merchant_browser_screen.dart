import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:bonde/core/theme/app_palette.dart';

bool isMerchantWebUrl(String value) {
  final uri = Uri.tryParse(value);
  return uri != null &&
      uri.scheme == 'https' &&
      uri.host.isNotEmpty &&
      uri.userInfo.isEmpty &&
      (!uri.hasPort || uri.port == 443);
}

class MerchantBrowserScreen extends StatefulWidget {
  const MerchantBrowserScreen({
    super.key,
    required this.url,
    required this.merchant,
  });
  final String url, merchant;
  @override
  State<MerchantBrowserScreen> createState() => _MerchantBrowserScreenState();
}

class _MerchantBrowserScreenState extends State<MerchantBrowserScreen> {
  WebViewController? _controller;
  String? _error;
  String _host = '';
  int _progress = 0;
  @override
  void initState() {
    super.initState();
    if (!isMerchantWebUrl(widget.url)) {
      _error = 'This merchant link could not be opened.';
      return;
    }
    _host = Uri.parse(widget.url).host;
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) => isMerchantWebUrl(request.url)
              ? NavigationDecision.navigate
              : NavigationDecision.prevent,
          onProgress: (value) {
            if (mounted) setState(() => _progress = value);
          },
          onPageStarted: (url) {
            if (mounted) {
              setState(() {
                _error = null;
                _host = Uri.parse(url).host;
              });
            }
          },
          onWebResourceError: (error) {
            if (error.isForMainFrame == true && mounted) {
              setState(
                () =>
                    _error = 'The merchant page could not load. Please retry.',
              );
            }
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: BackButton(
        onPressed: () async {
          if (await _controller?.canGoBack() ?? false) {
            await _controller!.goBack();
          } else if (context.mounted) {
            Navigator.pop(context);
          }
        },
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.merchant, style: const TextStyle(fontSize: 16)),
          Text(
            '🔒 $_host',
            style: const TextStyle(fontSize: 11, color: Brand.onSurfaceVariant),
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: 'Reload page',
          onPressed: () => _controller?.reload(),
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          color: const Color(0xFF332D13),
          child: const Text(
            'Complete any sign-in, verification or checkout on the merchant page, then return to Bonde.',
          ),
        ),
        if (_progress < 100 && _error == null)
          LinearProgressIndicator(value: _progress / 100),
        Expanded(
          child: _error != null
              ? Center(child: Text(_error!))
              : WebViewWidget(controller: _controller!),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Return to Agent'),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

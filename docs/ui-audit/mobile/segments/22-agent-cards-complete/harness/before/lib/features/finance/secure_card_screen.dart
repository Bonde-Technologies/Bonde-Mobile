import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:bonde/core/widgets/bonde_back_button.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';

const _sudoSecureFrameHost = 'proxy-iframe-main.sudoafrica.site';

bool allowSecureCardNavigation(String url, {required bool isMainFrame}) {
  if (url == 'about:blank') return true;
  if (isMainFrame) return false;
  final uri = Uri.tryParse(url);
  final host = uri?.host ?? '';
  return uri?.scheme == 'https' &&
      (host == _sudoSecureFrameHost ||
          host == 'securepro.xyz' ||
          host.endsWith('.securepro.xyz') ||
          host.endsWith('.sudo.cards'));
}

class SecureCardScreen extends StatefulWidget {
  const SecureCardScreen({
    super.key,
    required this.session,
    required this.production,
    required this.baseUrl,
  });
  final Map<String, dynamic> session;
  final bool production;
  final String baseUrl;
  @override
  State<SecureCardScreen> createState() => _SecureCardScreenState();
}

class _SecureCardScreenState extends State<SecureCardScreen>
    with WidgetsBindingObserver {
  late final WebViewController _controller;
  Timer? _expiry;
  String? _error;
  bool _closing = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xff151515))
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) =>
              allowSecureCardNavigation(
                request.url,
                isMainFrame: request.isMainFrame,
              )
              ? NavigationDecision.navigate
              : NavigationDecision.prevent,
          onWebResourceError: (error) {
            if (error.isForMainFrame == true && mounted) {
              setState(
                () => _error =
                    'Card details could not be displayed. Close and try again.',
              );
            }
          },
        ),
      );
    unawaited(
      _controller.loadHtmlString(
        secureCardHtml(widget.session, widget.production),
        baseUrl: widget.baseUrl,
      ),
    );
    _expiry = Timer(const Duration(seconds: 90), () => unawaited(_hide()));
  }

  Future<void> _hide() async {
    if (!mounted || _closing) return;
    final navigator = Navigator.of(context);
    final route = ModalRoute.of(context);
    _closing = true;
    _expiry?.cancel();
    setState(() {});
    // Remove provider frames before disposing the native view. Otherwise its
    // last rendered surface can retain the fields during a route transition.
    try {
      await _controller
          .runJavaScript('document.body.replaceChildren()')
          .timeout(const Duration(seconds: 2));
    } catch (_) {
      // A page that has not loaded yet still needs to be closed.
    }
    if (mounted && route != null && route.isActive && !route.isFirst) {
      navigator.removeRoute(route);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) unawaited(_hide());
  }

  @override
  void dispose() {
    _expiry?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_controller.clearCache());
    unawaited(_controller.clearLocalStorage());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope<void>(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) unawaited(_hide());
    },
    child: BondeScaffold(
      title: 'Card details',
      leading: Center(
        child: BondeBackButton(onPressed: () => unawaited(_hide())),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Offstage(
            offstage: _closing,
            child: _error == null
                ? WebViewWidget(controller: _controller)
                : Center(child: Text(_error!)),
          ),
          if (_closing) const Center(child: Text('Card details hidden.')),
        ],
      ),
    ),
  );
}

String secureCardHtml(Map<String, dynamic> session, bool production) {
  String js(Object? value) => jsonEncode(value).replaceAll('<', r'\u003c');
  return '''<!doctype html><html><head><meta name="viewport" content="width=device-width,initial-scale=1">
<meta http-equiv="Content-Security-Policy" content="default-src 'none'; script-src 'unsafe-inline' https://js.securepro.xyz; style-src 'unsafe-inline'; frame-src https://$_sudoSecureFrameHost https://*.securepro.xyz https://*.sudo.cards; connect-src https://*.securepro.xyz https://*.sudo.cards;">
<style>body{font:18px sans-serif;color:white;background:#151515;padding:24px}iframe{width:100%;border:0;height:48px}label{display:block;margin-top:24px}</style></head>
<body><label>Card number</label><div id="number"></div><label>Security code</label><div id="cvv2"></div>
<script src="https://js.securepro.xyz/sudo-show/1.1/ACiWvWF9tYAez4M498DHs.min.js"></script>
<script>const hideFields=()=>document.body.replaceChildren(document.createTextNode('Card details hidden.'));
setTimeout(hideFields,90000);
document.addEventListener('visibilitychange',()=>{if(document.hidden)hideFields();});
window.addEventListener('pagehide',hideFields);
const token=${js(session['token'])},card=${js(session['cardId'])};
for(const field of ['number','cvv2']) { const show=SecureProxy.create(${js(production ? 'vdl2xefo5' : 'we0dsa28s')});
show.request({name:field+'-text',method:'GET',path:'/cards/'+card+'/secure-data/'+field,
headers:{Authorization:'Bearer '+token},htmlWrapper:'text',jsonPathSelector:'data.'+field,serializers:[]}).render('#'+field); }
</script></body></html>''';
}

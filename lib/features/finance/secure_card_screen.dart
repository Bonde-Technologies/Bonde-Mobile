import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/router/app_routes.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/bonde_back_button.dart';
import '../cards/presentation/cards_action_owner.dart';
import '../cards/presentation/widgets/cards_design.dart';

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

bool validSecureCardSession(
  Map<String, dynamic> session, {
  String? expectedCardId,
}) =>
    session['token'] is String &&
    (session['token'] as String).trim().isNotEmpty &&
    session['cardId'] is String &&
    (session['cardId'] as String).trim().isNotEmpty &&
    (expectedCardId == null || session['cardId'] == expectedCardId);

enum SecureCardExit { closed, expired, interrupted }

class SecureCardScreen extends StatefulWidget {
  const SecureCardScreen({
    super.key,
    required this.session,
    required this.production,
    required this.baseUrl,
    this.openingLease,
    this.expiresAt,
    this.cardLabel,
  });
  final Map<String, dynamic> session;
  final bool production;
  final String baseUrl;
  final CardsSessionLease? openingLease;

  /// An absolute local privacy deadline, captured before the token request.
  final DateTime? expiresAt;
  final String? cardLabel;
  @override
  State<SecureCardScreen> createState() => _SecureCardScreenState();
}

class _SecureCardScreenState extends State<SecureCardScreen>
    with WidgetsBindingObserver {
  static const _actionText = TextStyle(
    fontFamily: 'Geist',
    fontFamilyFallback: ['Inter'],
    fontSize: 14,
    fontWeight: FontWeight.w600,
  );
  final _providerKey = GlobalKey();
  bool _hostLoaded = false, _clearFinished = false;
  WebViewController? _controller;
  late final CardsSessionLease _lease;
  late final DateTime _deadline;
  CardsActionOwner? _visibility;
  StreamSubscription<dynamic>? _sessionChanges;
  Timer? _expiry, _loadTimeout;
  Future<void>? _clearing;
  String? _error;
  bool _closing = false, _loading = true, _started = false;
  bool get _owned => mounted && _lease.active;
  bool get _usable =>
      _owned && !_closing && _error == null && _visibility?.active != false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lease = widget.openingLease ?? CardsSessionLease(context);
    final maximum = DateTime.now().add(const Duration(seconds: 90));
    _deadline = widget.expiresAt != null && widget.expiresAt!.isBefore(maximum)
        ? widget.expiresAt!
        : maximum;
    final origin = Uri.tryParse(widget.baseUrl);
    if (!_owned ||
        !validSecureCardSession(widget.session) ||
        origin == null ||
        !origin.hasAuthority ||
        origin.userInfo.isNotEmpty ||
        (origin.scheme != 'https' &&
            (widget.production || origin.scheme != 'http')) ||
        !_deadline.isAfter(DateTime.now())) {
      _error =
          'This secure session is no longer available. Return to Card Details and request a new session.';
      _loading = false;
      return;
    }
    _sessionChanges = _lease.changes?.listen((_) {
      if (!_owned) unawaited(_hide(SecureCardExit.interrupted));
    });
    _expiry = Timer(
      _deadline.difference(DateTime.now()),
      () => unawaited(_hide(SecureCardExit.expired)),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visibility ??= CardsActionOwner(
      context,
      onRetired: () => unawaited(_hide(SecureCardExit.interrupted)),
    );
    if (!_started && _error == null && !_closing) {
      _started = true;
      unawaited(_initialize(MediaQuery.textScalerOf(context).scale(18) / 18));
    }
  }

  Future<void> _initialize(double scale) async {
    _loadTimeout = Timer(
      const Duration(seconds: 20),
      () => _fail(
        'The secure view is taking too long to load. Return to Card Details and try a new session.',
      ),
    );
    try {
      final controller = _controller = WebViewController();
      await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      if (!_usable) return;
      await controller.setBackgroundColor(const Color(0xFF1B1B1D));
      if (!_usable) return;
      await controller.addJavaScriptChannel(
        'BondeSecureDisplay',
        onMessageReceived: (message) {
          if (message.message == 'failed') {
            _fail(
              'The provider could not display these details. Return to Card Details and try a new session.',
            );
          }
        },
      );
      if (!_usable) return;
      await controller.setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) =>
              allowSecureCardNavigation(
                request.url,
                isMainFrame: request.isMainFrame,
              )
              ? NavigationDecision.navigate
              : NavigationDecision.prevent,
          // This confirms the host document only, not provider-field readiness.
          onPageFinished: (_) {
            if (_usable) {
              _loadTimeout?.cancel();
              setState(() {
                _loading = false;
                _hostLoaded = true;
              });
            }
          },
          onWebResourceError: (_) => _fail(
            'Card details could not be displayed. Return to Card Details and try a new session.',
          ),
        ),
      );
      if (!_usable) return;
      final remaining = _deadline.difference(DateTime.now()).inMilliseconds;
      if (remaining <= 0) {
        await _hide(SecureCardExit.expired);
        return;
      }
      await controller.loadHtmlString(
        secureCardHtml(
          widget.session,
          widget.production,
          lifetimeMilliseconds: math.min(remaining, 90000),
          textScale: scale,
        ),
        baseUrl: widget.baseUrl,
      );
    } catch (_) {
      _fail(
        'Card details could not be opened. Return to Card Details and try a new session.',
      );
    }
  }

  void _fail(String message) {
    if (!_usable) return;
    _loadTimeout?.cancel();
    setState(() {
      _error = message;
      _loading = false;
    });
    unawaited(_clearFields());
  }

  Future<void> _clearFields() => _clearing ??= () async {
    try {
      await _controller
          ?.runJavaScript('document.body.replaceChildren()')
          .timeout(const Duration(seconds: 2));
    } catch (_) {
      /* Concealment must not wait forever for a failed native view. */
    }
    if (mounted) setState(() => _clearFinished = true);
  }();
  Future<void> _hide([SecureCardExit reason = SecureCardExit.closed]) async {
    if (!mounted || _closing) return;
    final navigator = Navigator.of(context), route = ModalRoute.of(context);
    _expiry?.cancel();
    _loadTimeout?.cancel();
    setState(() => _closing = true);
    await _clearFields();
    if (mounted && route != null && route.isActive && !route.isFirst) {
      navigator.removeRoute(route, reason);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      unawaited(_hide(SecureCardExit.interrupted));
    }
  }

  @override
  void dispose() {
    _expiry?.cancel();
    _loadTimeout?.cancel();
    _sessionChanges?.cancel();
    _visibility?.dispose();
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_controller?.clearCache().catchError((_) {}));
    unawaited(_controller?.clearLocalStorage().catchError((_) {}));
    super.dispose();
  }

  Widget _status(
    String title,
    String message,
    IconData icon, {
    bool progress = false,
  }) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xFF1B1B1D),
      border: Border.all(color: const Color(0xFF303033)),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Brand.primary),
        const SizedBox(height: 12),
        Text(
          title,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Text(message),
        if (progress) ...[
          const SizedBox(height: 16),
          const LinearProgressIndicator(
            semanticsLabel: 'Opening secure card view',
          ),
        ],
      ],
    ),
  );
  @override
  Widget build(BuildContext context) => PopScope<dynamic>(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) unawaited(_hide());
    },
    child: CardsScaffold(
      title: 'Card details',
      leading: Center(
        child: BondeBackButton(onPressed: () => unawaited(_hide())),
      ),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (_closing) ...[
                _status(
                  'Card details hidden.',
                  'This temporary display has closed. Open View card details again for a new session.',
                  Icons.lock_outline,
                ),
                if (ModalRoute.of(context)?.isFirst == true &&
                    GoRouter.maybeOf(context) != null) ...[
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _clearFinished
                        ? () => context.go(AppRoutes.cards)
                        : null,
                    child: const Text('Back to Cards', style: _actionText),
                  ),
                ],
              ] else ...[
                if (widget.cardLabel != null && _owned) ...[
                  Text(
                    widget.cardLabel!,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 16),
                ],
                if (_error != null)
                  _status(
                    'Secure view unavailable',
                    _error!,
                    Icons.info_outline,
                  )
                else if (_loading)
                  _status(
                    'Opening secure card view',
                    'Your card provider is opening a temporary display. It closes automatically within 90 seconds.',
                    Icons.lock_outline,
                    progress: true,
                  )
                else ...[
                  const Text(
                    'Temporary secure display',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Card number and security code are displayed by your card provider. This view closes automatically within 90 seconds.',
                  ),
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: SizedBox(
                      height:
                          340 *
                          (MediaQuery.textScalerOf(context).scale(18) / 18)
                              .clamp(1.0, 2.0),
                      child: WebViewWidget(
                        key: _providerKey,
                        controller: _controller!,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'If fields stay blank, return to Card Details and request a new session. Provider fields may have their own display controls.',
                    style: TextStyle(color: Brand.onSurfaceVariant),
                  ),
                ],
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => unawaited(_hide()),
                    child: const Text(
                      'Back to Card Details',
                      style: _actionText,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Returning or leaving the app hides this display. Details are not copied to your clipboard automatically.',
                  style: TextStyle(color: Brand.onSurfaceVariant),
                ),
              ],
            ],
          ),
          // Keep the same native view alive, unpainted and outside semantics,
          // until its bounded DOM-clearing attempt has finished.
          if ((_closing || _error != null) && _hostLoaded && !_clearFinished)
            Offstage(
              child: SizedBox(
                height: 340,
                child: WebViewWidget(
                  key: _providerKey,
                  controller: _controller!,
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

String secureCardHtml(
  Map<String, dynamic> session,
  bool production, {
  int lifetimeMilliseconds = 90000,
  double textScale = 1,
}) {
  String js(Object? value) => jsonEncode(value).replaceAll('<', r'\u003c');
  return '''<!doctype html><html><head><meta name="viewport" content="width=device-width,initial-scale=1">
<meta http-equiv="Content-Security-Policy" content="default-src 'none'; script-src 'unsafe-inline' https://js.securepro.xyz; style-src 'unsafe-inline'; frame-src https://$_sudoSecureFrameHost https://*.securepro.xyz https://*.sudo.cards; connect-src https://*.securepro.xyz https://*.sudo.cards;">
<meta name="referrer" content="no-referrer"><style>html{font-size:${18 * textScale.clamp(1.0, 2.0)}px}body{font:1rem sans-serif;color:white;background:#1b1b1d;margin:0;padding:16px;overflow-wrap:anywhere}iframe{display:block;width:100%;border:0;min-height:${48 * textScale.clamp(1.0, 2.0)}px}label{display:block;margin:24px 0 8px}</style></head>
<body><label>Card number</label><div id="number"></div><label>Security code</label><div id="cvv2"></div>
<script src="https://js.securepro.xyz/sudo-show/1.1/ACiWvWF9tYAez4M498DHs.min.js"></script>
<script>const hideFields=()=>document.body.replaceChildren(document.createTextNode('Card details hidden.'));
setTimeout(hideFields,${lifetimeMilliseconds.clamp(1, 90000)});
document.addEventListener('visibilitychange',()=>{if(document.hidden)hideFields();});
window.addEventListener('pagehide',hideFields);
const reportFailure=()=>{hideFields();if(window.BondeSecureDisplay)BondeSecureDisplay.postMessage('failed');};
window.addEventListener('error',reportFailure);
window.addEventListener('unhandledrejection',reportFailure);
try {
const token=${js(session['token'])},card=${js(session['cardId'])};
for(const field of ['number','cvv2']) { const show=SecureProxy.create(${js(production ? 'vdl2xefo5' : 'we0dsa28s')});
show.request({name:field+'-text',method:'GET',path:'/cards/'+encodeURIComponent(card)+'/secure-data/'+field,
headers:{Authorization:'Bearer '+token},htmlWrapper:'text',jsonPathSelector:'data.'+field,serializers:[]}).render('#'+field); }
} catch (_) { reportFailure(); }
</script></body></html>''';
}

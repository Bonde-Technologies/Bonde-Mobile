import 'dart:async';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/di.dart';
import '../../../core/errors/api_failure.dart';
import '../../../core/models/session_state.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/services/biometric_service.dart';
import '../../../core/theme/app_palette.dart';
import '../../auth/presentation/session_cubit.dart';
import '../data/passcode_repository.dart';

/// Session unlock may use enabled device biometrics. PIN callbacks always
/// require an explicit server-validated four-digit PIN, never a local scan.
class EnterPasscodeScreen extends StatefulWidget {
  const EnterPasscodeScreen({
    super.key,
    this.reason = 'Passcode is required to complete the transaction',
    this.onValidated,
    this.allowBiometrics = true,
  });
  final String reason;
  final bool allowBiometrics;

  /// Delivered once, only after server validation. An embedding outside the
  /// app's SessionCubit still relies on its caller's authenticated API scope.
  final void Function(String passcode)? onValidated;
  @override
  State<EnterPasscodeScreen> createState() => _EnterPasscodeScreenState();
}

class _EnterPasscodeScreenState extends State<EnterPasscodeScreen>
    with WidgetsBindingObserver {
  late final PasscodeRepository _repository;
  late final BiometricService _biometric;
  SessionCubit? _session;
  int? _revision;
  String? _accountId;
  StreamSubscription<SessionState>? _subscription;
  CancelToken? _request;
  BiometricPrompt? _prompt;
  Timer? _statusTimer;
  Completer<void>? _visibility;
  String _entered = '', _accepted = '';
  String? _feedback;
  bool _errorRed = false, _busy = false, _success = false, _done = false;
  bool _serverLocked = false, _pinOnly = false, _sessionLost = false;
  bool _scanReady = false,
      _enabled = false,
      _checkingScan = false,
      _preferenceUnknown = false;
  bool _native = false;
  int _attempt = 0, _inputEpoch = 0, _probe = 0;

  bool get _bioPolicy => widget.onValidated == null && widget.allowBiometrics;
  bool get _foreground =>
      WidgetsBinding.instance.lifecycleState == null ||
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
  bool get _owned {
    if (!mounted || _sessionLost) return false;
    final session = _session;
    if (session == null) return widget.onValidated != null;
    final state = session.state;
    return !session.isClosed &&
        session.enrollmentRevision == _revision &&
        state is SessionAuthenticated &&
        state.passcodeSet == true &&
        (_accountId == null || state.user?.id == _accountId) &&
        (widget.onValidated == null || state.passcodeUnlocked);
  }

  bool get _visible =>
      _owned && _foreground && (ModalRoute.of(context)?.isCurrent ?? true);
  bool get _acceptsInput =>
      !_busy &&
      !_success &&
      !_done &&
      !_serverLocked &&
      !_sessionLost &&
      _owned;
  bool get _showScan => _bioPolicy && _scanReady && !_pinOnly;
  bool _active(int version) => _visible && _attempt == version && !_done;

  @override
  void initState() {
    super.initState();
    _repository = getIt<PasscodeRepository>();
    _biometric = getIt<BiometricService>();
    try {
      _session = context.read<SessionCubit>();
    } on ProviderNotFoundException {
      /* Standalone PIN callbacks retain server/caller authorization. */
    }
    final session = _session;
    if (session != null) {
      _revision = session.enrollmentRevision;
      final state = session.state;
      _accountId = state is SessionAuthenticated ? state.user?.id : null;
      _subscription = session.stream.listen((_) {
        if (_owned) return;
        _invalidate();
        if (mounted) {
          setState(() {
            _sessionLost = true;
            _feedback =
                'Your session changed. Reopen verification from your current account.';
            _errorRed = false;
          });
        }
      });
    } else if (widget.onValidated == null) {
      _sessionLost = true;
      _feedback = 'Sign in again to unlock Bonde.';
    }
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshScan());
  }

  @override
  void didUpdateWidget(covariant EnterPasscodeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.onValidated != widget.onValidated ||
        oldWidget.allowBiometrics != widget.allowBiometrics ||
        oldWidget.reason != widget.reason) {
      _invalidate();
      _scanReady = false;
      WidgetsBinding.instance.addPostFrameCallback((_) => _refreshScan());
    }
  }

  void _signal() {
    final waiting = _visibility;
    _visibility = null;
    if (waiting != null && !waiting.isCompleted) waiting.complete();
  }

  Future<bool> _waitActive(int version) async {
    while (_owned && _attempt == version && !_done) {
      if (_visible) return true;
      _visibility ??= Completer<void>();
      await _visibility!.future;
    }
    return false;
  }

  void _invalidate() {
    _attempt++;
    _signal();
    _checkingScan = false;
    _inputEpoch++;
    _probe++;
    _statusTimer?.cancel();
    _statusTimer = null;
    _request?.cancel('Passcode verification abandoned');
    _request = null;
    final prompt = _prompt;
    _prompt = null;
    if (prompt != null) unawaited(prompt.cancel());
    _entered = '';
    _accepted = '';
    _busy = false;
    _success = false;
  }

  void _interrupt() {
    if (!mounted || _done) return;
    final hadWork = _busy || _success || _entered.isNotEmpty;
    _invalidate();
    if (hadWork) {
      setState(() {
        _feedback =
            'Verification was interrupted. Enter your passcode again to continue.';
        _errorRed = false;
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    ModalRoute.of(context);
    _signal();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !(ModalRoute.of(context)?.isCurrent ?? true)) _interrupt();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _signal();
    // The owned native dialog may make the app inactive; tolerate that state.
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _interrupt();
    }
    if (state == AppLifecycleState.resumed) unawaited(_refreshScan());
  }

  @override
  void dispose() {
    _invalidate();
    _subscription?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _refreshScan() async {
    if (!mounted || !_bioPolicy || !_visible || _busy || _done || _pinOnly) {
      return;
    }
    final version = ++_probe;
    _checkingScan = true;
    try {
      final enabled = await _biometric.isBiometricEnabled();
      final capability = enabled ? await _biometric.capability() : null;
      if (!mounted || !_visible || version != _probe || _busy) return;
      setState(() {
        _enabled = enabled;
        _preferenceUnknown = false;
        _scanReady = enabled && capability?.ready == true;
      });
    } catch (_) {
      if (mounted && _visible && version == _probe && !_busy) {
        setState(() {
          _scanReady = false;
          _preferenceUnknown = true;
          _feedback =
              'Biometric access could not be checked. Enter your Bonde passcode.';
          _errorRed = false;
        });
      }
    } finally {
      if (version == _probe) _checkingScan = false;
    }
  }

  void _digit(String digit, int epoch) {
    if (!_acceptsInput ||
        !_visible ||
        epoch != _inputEpoch ||
        _entered.length >= 4) {
      return;
    }
    setState(() {
      _feedback = null;
      _errorRed = false;
      _entered += digit;
    });
    if (_entered.length == 4) unawaited(_verify());
  }

  void _delete(int epoch) {
    if (!_acceptsInput ||
        !_visible ||
        epoch != _inputEpoch ||
        _entered.isEmpty) {
      return;
    }
    setState(() {
      _feedback = null;
      _errorRed = false;
      _entered = _entered.substring(0, _entered.length - 1);
    });
  }

  KeyEventResult _keyboard(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final digit = event.character ?? event.logicalKey.keyLabel;
    if (RegExp(r'^[0-9]$').hasMatch(digit)) {
      _digit(digit, _inputEpoch);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.backspace ||
        event.logicalKey == LogicalKeyboardKey.delete) {
      _delete(_inputEpoch);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Future<void> _verify() async {
    if (!_acceptsInput || !_visible || _entered.length != 4) return;
    final code = _entered;
    final version = ++_attempt;
    _request = CancelToken();
    setState(() {
      _busy = true;
      _native = false;
      _feedback = null;
    });
    try {
      await _repository.validate(code, cancelToken: _request);
      if (await _waitActive(version)) _succeed(version, code);
    } catch (error) {
      if (!await _waitActive(version)) return;
      final failure = error is ApiFailure ? error : null;
      final locked =
          failure?.code == 'PASSCODE_LOCKED' ||
          (failure?.message.startsWith(
                'Too many failed attempts. Passcode locked for ',
              ) ??
              false);
      if (locked) {
        _serverLocked = true;
        _pinOnly = true;
        _scanReady = false;
        _fail(
          '${failure!.message}. Wait for the stated time, then choose Try Again.',
          red: true,
        );
      } else if (failure?.statusCode == 401 &&
          (failure?.code == 'PASSCODE_INVALID' ||
              failure?.message == 'Invalid passcode' ||
              failure?.message == 'Passcode is incorrect')) {
        _fail('Incorrect passcode. Enter all four digits again.', red: true);
      } else if (failure?.statusCode == 401 || failure?.statusCode == 403) {
        _sessionLost = true;
        _fail(
          'Your session could not be verified. Sign in again to continue.',
          red: true,
        );
      } else {
        _fail(
          'Could not verify your passcode. Check your connection and enter it again.',
          red: true,
        );
      }
    }
  }

  Future<void> _scan() async {
    if (!_bioPolicy || !_showScan || !_acceptsInput || !_visible) return;
    final version = ++_attempt;
    _inputEpoch++;
    _entered = '';
    _accepted = '';
    setState(() {
      _busy = true;
      _native = true;
      _feedback = null;
      _errorRed = false;
    });
    try {
      final enabled = await _biometric.isBiometricEnabled();
      if (!await _waitActive(version)) return;
      if (!enabled) {
        if (_active(version)) {
          _enabled = false;
          _scanReady = false;
          _fail('Biometric access is off. Enter your Bonde passcode.');
        }
        return;
      }
      final capability = await _biometric.capability();
      if (!await _waitActive(version)) return;
      if (!capability.ready) {
        _scanReady = false;
        _fail('Biometrics are unavailable. Enter your Bonde passcode.');
        return;
      }
      final prompt = _biometric.beginVerification(
        reason: 'Unlock Bonde on this device',
      );
      _prompt = prompt;
      final outcome = await prompt.result;
      if (identical(_prompt, prompt)) _prompt = null;
      if (!await _waitActive(version)) return;
      if (!outcome.succeeded) {
        if (outcome.issue != BiometricIssue.canceled &&
            outcome.issue != BiometricIssue.notRecognized) {
          _scanReady = false;
        }
        _fail(
          outcome.issue == BiometricIssue.canceled
              ? 'Verification canceled. Enter your passcode or choose Scan to try again.'
              : 'Biometric verification was not completed. Enter your Bonde passcode.',
          red: outcome.issue != BiometricIssue.canceled,
        );
        return;
      }
      final stillEnabled = await _biometric.isBiometricEnabled();
      if (!await _waitActive(version)) return;
      if (!stillEnabled) {
        _scanReady = false;
        _fail('Biometric access is off. Enter your Bonde passcode.');
        return;
      }
      _succeed(version, null);
    } catch (_) {
      if (await _waitActive(version)) {
        _fail('Biometrics are unavailable. Enter your Bonde passcode.');
      }
    }
  }

  void _fail(String message, {bool red = false}) {
    _entered = '';
    _accepted = '';
    _inputEpoch++;
    setState(() {
      _busy = false;
      _success = false;
      _feedback = message;
      _errorRed = red;
    });
  }

  void _succeed(int version, String? code) {
    if (!_active(version) ||
        (widget.onValidated != null && (code?.length != 4))) {
      return;
    }
    _entered = '';
    _accepted = widget.onValidated != null ? code! : '';
    setState(() {
      _success = true;
      _busy = true;
      _feedback = 'Identity verified';
      _errorRed = false;
    });
    _statusTimer?.cancel();
    _statusTimer = Timer(const Duration(milliseconds: 600), () {
      if (!_active(version)) {
        _interrupt();
        return;
      }
      final callback = widget.onValidated;
      final accepted = _accepted;
      _done = true;
      _accepted = '';
      _entered = '';
      _inputEpoch++;
      setState(() => _busy = false);
      if (callback != null) {
        if (accepted.length == 4) callback(accepted);
      } else {
        _session?.unlockPasscode();
        if (mounted) context.go(AppRoutes.home);
      }
    });
  }

  void _retryPin() {
    if (_busy || _done || !_visible) return;
    setState(() {
      _serverLocked = false;
      _feedback = 'Enter your passcode again after the stated wait.';
      _errorRed = false;
    });
  }

  void _back() {
    if (!Navigator.of(context).canPop()) return;
    _invalidate();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final epoch = _inputEpoch;
    final count = _success ? 4 : _entered.length;
    final canBack = Navigator.of(context).canPop();
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: Brand.background,
          systemNavigationBarContrastEnforced: false,
        ),
        child: Focus(
          autofocus: true,
          onKeyEvent: _keyboard,
          child: Scaffold(
            backgroundColor: Brand.background,
            body: Stack(
              fit: StackFit.expand,
              children: [
                const IgnorePointer(child: CustomPaint(painter: _EntryGlow())),
                SafeArea(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 390),
                      child: SingleChildScrollView(
                        key: const ValueKey('passcode-entry-scroll'),
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Align(
                              alignment: Alignment.centerLeft,
                              child: SizedBox.square(
                                dimension: 44,
                                child: IconButton(
                                  tooltip: 'Back',
                                  onPressed: canBack ? _back : null,
                                  style: IconButton.styleFrom(
                                    backgroundColor: const Color(0xFF1B1B1D),
                                    disabledBackgroundColor: const Color(
                                      0xFF1B1B1D,
                                    ),
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.arrow_back_ios_new,
                                    size: 16,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 46),
                            Semantics(
                              header: true,
                              child: const Text(
                                'Enter Passcode',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Geist',
                                  fontSize: 24,
                                  height: 31 / 24,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 300,
                                  minHeight: 36,
                                ),
                                child: Text(
                                  widget.reason,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontFamily: 'Geist',
                                    fontSize: 14,
                                    height: 18 / 14,
                                    color: Color(0xFFC8C8C9),
                                  ),
                                ),
                              ),
                            ),
                            if (_feedback != null) ...[
                              const SizedBox(height: 12),
                              Semantics(
                                liveRegion: true,
                                child: Text(
                                  _feedback!,
                                  key: const ValueKey(
                                    'passcode-entry-feedback',
                                  ),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: 'Geist',
                                    fontSize: 14,
                                    height: 1.4,
                                    color: _success
                                        ? Brand.success
                                        : _errorRed
                                        ? Brand.error
                                        : const Color(0xFFC8C8C9),
                                  ),
                                ),
                              ),
                            ],
                            if (_serverLocked)
                              TextButton(
                                onPressed: _retryPin,
                                style: TextButton.styleFrom(
                                  foregroundColor: Brand.primary,
                                  minimumSize: const Size(48, 48),
                                ),
                                child: const Text(
                                  'Try Again',
                                  style: TextStyle(
                                    fontFamily: 'Geist',
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                            if (_bioPolicy &&
                                !_showScan &&
                                !_pinOnly &&
                                !_busy &&
                                !_done &&
                                !_sessionLost &&
                                (_enabled || _preferenceUnknown))
                              TextButton(
                                onPressed: _checkingScan
                                    ? null
                                    : () => unawaited(_refreshScan()),
                                style: TextButton.styleFrom(
                                  foregroundColor: Brand.primary,
                                  minimumSize: const Size(48, 48),
                                ),
                                child: const Text(
                                  'Check Biometrics',
                                  style: TextStyle(
                                    fontFamily: 'Geist',
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                            const SizedBox(height: 28),
                            Semantics(
                              label: 'Passcode entry',
                              value: '$count of 4 digits entered',
                              liveRegion: true,
                              excludeSemantics: true,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(
                                  4,
                                  (index) => Container(
                                    key: ValueKey('passcode-entry-dot-$index'),
                                    width: 16.08,
                                    height: 16.08,
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: _success
                                          ? Brand.success
                                          : index < count
                                          ? Brand.primary
                                          : Colors.transparent,
                                      border: Border.all(
                                        width: 1,
                                        color: _success
                                            ? Brand.success
                                            : _errorRed
                                            ? Brand.error
                                            : index < count
                                            ? Brand.primary
                                            : const Color(0xFFC8C8C9),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            if (_busy && !_success) ...[
                              const SizedBox(height: 12),
                              Semantics(
                                liveRegion: true,
                                child: Text(
                                  _native
                                      ? 'Complete verification in your device’s prompt.'
                                      : 'Checking passcode…',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontFamily: 'Geist',
                                    fontSize: 14,
                                    height: 1.4,
                                    color: Color(0xFFC8C8C9),
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 62),
                            Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 318,
                                ),
                                child: LayoutBuilder(
                                  builder: (context, box) {
                                    final size = math.min(
                                      86.0,
                                      (box.maxWidth - 24) / 3,
                                    );
                                    Widget key(
                                      String label, {
                                      String? digit,
                                      bool delete = false,
                                    }) {
                                      final VoidCallback? action =
                                          !_acceptsInput
                                          ? null
                                          : delete
                                          ? () => _delete(epoch)
                                          : () => _digit(digit!, epoch);
                                      return Semantics(
                                        label: label,
                                        button: true,
                                        enabled: action != null,
                                        excludeSemantics: true,
                                        onTap: action,
                                        child: InkWell(
                                          key: ValueKey(
                                            delete
                                                ? 'passcode-entry-key-delete'
                                                : 'passcode-entry-key-$digit',
                                          ),
                                          onTap: action,
                                          excludeFromSemantics: true,
                                          customBorder: const CircleBorder(),
                                          child: Container(
                                            width: size,
                                            height: size,
                                            alignment: Alignment.center,
                                            decoration: const BoxDecoration(
                                              color: Color(0xFF232225),
                                              shape: BoxShape.circle,
                                            ),
                                            child: delete
                                                ? const Icon(
                                                    Icons.backspace_rounded,
                                                    color: Colors.white,
                                                    size: 26,
                                                  )
                                                : Text(
                                                    digit!,
                                                    style: const TextStyle(
                                                      fontFamily: 'Geist',
                                                      fontSize: 34.4,
                                                      height: 1,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: Colors.white,
                                                    ),
                                                  ),
                                          ),
                                        ),
                                      );
                                    }

                                    return Column(
                                      children: [
                                        for (var row = 0; row < 4; row++) ...[
                                          if (row > 0)
                                            const SizedBox(height: 27),
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: row < 3
                                                ? List.generate(3, (col) {
                                                    final digit =
                                                        '${row * 3 + col + 1}';
                                                    return key(
                                                      digit,
                                                      digit: digit,
                                                    );
                                                  })
                                                : [
                                                    _showScan
                                                        ? Semantics(
                                                            label:
                                                                'Use device biometrics',
                                                            button: true,
                                                            enabled:
                                                                _acceptsInput,
                                                            excludeSemantics:
                                                                true,
                                                            onTap: _acceptsInput
                                                                ? () =>
                                                                      unawaited(
                                                                        _scan(),
                                                                      )
                                                                : null,
                                                            child: InkWell(
                                                              key: const ValueKey(
                                                                'passcode-scan-button',
                                                              ),
                                                              onTap:
                                                                  _acceptsInput
                                                                  ? () => unawaited(
                                                                      _scan(),
                                                                    )
                                                                  : null,
                                                              excludeFromSemantics:
                                                                  true,
                                                              customBorder:
                                                                  const CircleBorder(),
                                                              child: Container(
                                                                width: size,
                                                                height: size,
                                                                alignment:
                                                                    Alignment
                                                                        .center,
                                                                decoration: const BoxDecoration(
                                                                  color: Color(
                                                                    0xFF232225,
                                                                  ),
                                                                  shape: BoxShape
                                                                      .circle,
                                                                ),
                                                                child: Image.asset(
                                                                  'assets/icons/passcode/scan.png',
                                                                  width: 34,
                                                                  height: 34,
                                                                  excludeFromSemantics:
                                                                      true,
                                                                ),
                                                              ),
                                                            ),
                                                          )
                                                        : SizedBox.square(
                                                            dimension: size,
                                                          ),
                                                    key('0', digit: '0'),
                                                    key(
                                                      'Delete last digit',
                                                      delete: true,
                                                    ),
                                                  ],
                                          ),
                                        ],
                                      ],
                                    );
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Figma's300px orange ellipse,15% layer opacity ×49% fill, blurred80px.
class _EntryGlow extends CustomPainter {
  const _EntryGlow();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFFF4B00).withValues(alpha: .15 * .49)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 80);
    canvas.drawCircle(
      Offset(size.width / 2 + 28, math.min(272, size.height * .5)),
      150,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _EntryGlow oldDelegate) => false;
}

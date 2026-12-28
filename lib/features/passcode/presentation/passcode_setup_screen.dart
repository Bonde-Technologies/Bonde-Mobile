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
import '../../../core/storage/prefs_storage.dart';
import '../../../core/theme/app_palette.dart';
import '../../auth/presentation/session_cubit.dart';
import '../data/passcode_repository.dart';
import 'widgets/passcode_success_sheet.dart';

enum PasscodeSetupStep { create, confirm }

/// Four masked digits and a device-independent keypad. No PIN is persisted
/// locally or placed in editable fields, semantics, feedback or recovery state.
class PasscodeSetupScreen extends StatefulWidget {
  const PasscodeSetupScreen({super.key});
  @override
  State<PasscodeSetupScreen> createState() => _PasscodeSetupScreenState();
}

class _PasscodeSetupScreenState extends State<PasscodeSetupScreen>
    with WidgetsBindingObserver {
  late final PasscodeRepository _repository;
  late final SessionCubit _session;
  late final int _revision;
  String? _accountId;
  StreamSubscription<SessionState>? _subscription;
  CancelToken? _request;
  Completer<void>? _visibilityChanged;
  PasscodeSetupStep _step = PasscodeSetupStep.create;
  String _created = '', _entered = '';
  String? _error;
  bool _busy = false, _failed = false, _saved = false, _sheetOpen = false;
  bool _sessionLost = false;
  int _inputEpoch = 0, _attempt = 0, _handoffEpoch = 0;

  bool get _confirm => _step == PasscodeSetupStep.confirm;
  bool get _owned {
    final current = _session.state;
    return mounted &&
        !_session.isClosed &&
        _revision == _session.enrollmentRevision &&
        current is SessionAuthenticated &&
        (_accountId == null || current.user?.id == _accountId);
  }

  bool get _foreground =>
      WidgetsBinding.instance.lifecycleState == null ||
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
  bool get _visible =>
      _owned && _foreground && (ModalRoute.of(context)?.isCurrent ?? true);
  bool get _acceptsInput => !_busy && !_saved && !_failed && !_sessionLost;

  @override
  void initState() {
    super.initState();
    _repository = getIt<PasscodeRepository>();
    _session = context.read<SessionCubit>();
    _revision = _session.enrollmentRevision;
    final state = _session.state;
    _accountId = state is SessionAuthenticated ? state.user?.id : null;
    _subscription = _session.stream.listen((_) {
      if (_owned) return;
      _attempt++;
      _request?.cancel('Passcode setup session changed');
      _clearSecrets();
      _notifyVisibility();
      if (mounted) {
        setState(() {
          _sessionLost = true;
          _busy = false;
          _error =
              'Your session changed. Reopen setup from your current account.';
        });
      }
    });
    WidgetsBinding.instance.addObserver(this);
  }

  void _clearSecrets() {
    _entered = '';
    _created = '';
    _inputEpoch++;
  }

  void _notifyVisibility() {
    final waiting = _visibilityChanged;
    _visibilityChanged = null;
    if (waiting != null && !waiting.isCompleted) waiting.complete();
  }

  bool _active(int version) => _owned && _attempt == version;
  Future<bool> _waitVisible(int version) async {
    while (_active(version) && !_visible) {
      _visibilityChanged ??= Completer<void>();
      await _visibilityChanged!.future;
    }
    return _active(version);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    ModalRoute.of(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _notifyVisibility();
      if (_saved && !_sheetOpen && !_visible && _busy) _pauseHandoff();
      if (!(ModalRoute.of(context)?.isCurrent ?? true) &&
          !_sheetOpen &&
          !_busy &&
          !_saved) {
        _resetForPrivacy();
      }
    });
  }

  void _resetForPrivacy() {
    if (_entered.isEmpty && _created.isEmpty) return;
    setState(() {
      _clearSecrets();
      _step = PasscodeSetupStep.create;
      _error = 'Setup was paused. Create your passcode again to continue.';
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_saved && state != AppLifecycleState.resumed) _pauseHandoff();
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      if (_busy || _saved) {
        _clearSecrets();
      } else {
        _resetForPrivacy();
      }
    }
    _notifyVisibility();
  }

  @override
  void dispose() {
    _attempt++;
    _clearSecrets();
    _request?.cancel('Passcode setup disposed');
    _subscription?.cancel();
    _notifyVisibility();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _digit(String digit, int epoch) {
    if (!_acceptsInput ||
        !_visible ||
        epoch != _inputEpoch ||
        _entered.length >= 4) {
      return;
    }
    setState(() {
      _error = null;
      _entered += digit;
    });
    if (_entered.length != 4) return;
    if (!_confirm) {
      setState(() {
        _created = _entered;
        _entered = '';
        _step = PasscodeSetupStep.confirm;
        _inputEpoch++;
      });
    } else if (_entered == _created) {
      unawaited(_submit(_entered));
    } else {
      setState(() {
        _entered = '';
        _inputEpoch++;
        _error = 'Passcodes don’t match. Re-enter your passcode.';
      });
    }
  }

  void _delete(int epoch) {
    if (!_acceptsInput ||
        !_visible ||
        epoch != _inputEpoch ||
        _entered.isEmpty) {
      return;
    }
    setState(() {
      _error = null;
      _entered = _entered.substring(0, _entered.length - 1);
    });
  }

  KeyEventResult _keyboard(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final value = event.character ?? event.logicalKey.keyLabel;
    if (RegExp(r'^[0-9]$').hasMatch(value)) {
      _digit(value, _inputEpoch);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.backspace ||
        event.logicalKey == LogicalKeyboardKey.delete) {
      _delete(_inputEpoch);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _back() {
    if (_busy || _saved || _sheetOpen || _sessionLost) return;
    _attempt++;
    if (_confirm || _failed) {
      setState(() {
        _clearSecrets();
        _step = PasscodeSetupStep.create;
        _error = null;
        _failed = false;
      });
    } else if (context.canPop()) {
      _clearSecrets();
      context.pop();
    }
  }

  Future<void> _submit(String code) async {
    if (_busy || _saved || !_visible) return;
    final version = ++_attempt;
    _request = CancelToken();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _repository.create(code, cancelToken: _request);
    } catch (error) {
      if (!_active(version)) return;
      _clearSecrets();
      if (error is ApiFailure && error.statusCode == 409) {
        if (await _waitVisible(version)) _verifyExisting();
        return;
      }
      setState(() {
        _busy = false;
        _failed = true;
        _error =
            'Setup could not be confirmed. Retry Setup checks whether a passcode was saved before you create one again.';
      });
      return;
    }
    if (!_active(version)) return;
    _clearSecrets();
    _saved = true;
    await _finishSaved(version);
  }

  void _verifyExisting() {
    if (!_owned) return;
    _clearSecrets();
    // A 409 or status probe proves existence, never knowledge of that PIN.
    _session.requireExistingPasscodeUnlock();
    if (mounted) context.go(AppRoutes.enterPasscode);
  }

  Future<void> _retry() async {
    if (_busy || _sessionLost || !_visible) return;
    final version = ++_attempt;
    if (_saved) {
      setState(() => _busy = true);
      await _continueSafely(version);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final exists = await _repository.hasPasscode();
      if (!await _waitVisible(version) || !mounted) return;
      if (exists) {
        _verifyExisting();
        return;
      }
      setState(() {
        _busy = false;
        _failed = false;
        _step = PasscodeSetupStep.create;
        _clearSecrets();
        _error = 'Create your passcode again to retry setup.';
      });
    } catch (_) {
      if (!_active(version)) return;
      setState(() {
        _busy = false;
        _error =
            'Could not check saved setup. Check your connection and retry. Your passcode has not been confirmed.';
      });
    }
  }

  Future<void> _finishSaved(int version) async {
    if (!await _waitVisible(version) || !mounted) return;
    _session.setPasscodeSet(true);
    _session.unlockPasscode();
    // Profile refresh failure must never be treated as failed PIN persistence.
    try {
      await _session.refreshProfileNow();
    } catch (_) {
      /* Retry hydration through the normal gate. */
    }
    if (!await _waitVisible(version) || !mounted) return;
    _sheetOpen = true;
    final receiptEpoch = _handoffEpoch;
    final result = await PasscodeSuccessSheet.show(context);
    _sheetOpen = false;
    if (!_active(version)) return;
    if (result == null || receiptEpoch != _handoffEpoch || !_visible) {
      _pauseHandoff();
      return;
    }
    await _continueSafely(version);
  }

  void _pauseHandoff() {
    _handoffEpoch++;
    if (!mounted || !_owned) return;
    setState(() {
      _busy = false;
      _error = 'Your passcode is saved. Tap Continue when you are ready.';
    });
  }

  Future<void> _continueSafely(int version) async {
    if (!_active(version) || !_visible) return;
    final lease = ++_handoffEpoch;
    bool current() => _active(version) && _visible && lease == _handoffEpoch;
    try {
      final prefs = getIt<PrefsStorage>();
      final offered = await prefs.getBiometricsPrompted();
      if (!mounted || !current()) return;
      if (offered) {
        context.go(AppRoutes.home);
        return;
      }
      final available = await getIt<BiometricService>().isBiometricAvailable();
      if (!mounted || !current()) return;
      await prefs.setBiometricsPrompted(true);
      if (!mounted || !current()) return;
      context.go(available ? AppRoutes.biometrics : AppRoutes.home);
    } catch (_) {
      if (!mounted || !current()) return;
      setState(() {
        _busy = false;
        _error =
            'Your passcode is saved. Could not continue setup. Try Continue again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final epoch = _inputEpoch;
    final count = _saved || (_busy && !_failed) ? 4 : _entered.length;
    final canBack =
        !_busy &&
        !_saved &&
        !_sessionLost &&
        (_confirm || _failed || context.canPop());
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
                const IgnorePointer(child: CustomPaint(painter: _SetupGlow())),
                SafeArea(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 390),
                      child: SingleChildScrollView(
                        key: const ValueKey('passcode-setup-scroll'),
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
                              child: Text(
                                _confirm
                                    ? 'Confirm Passcode'
                                    : 'Create Passcode',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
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
                                  _confirm
                                      ? 'Re-enter your 4-digit passcode'
                                      : 'Choose a 4-digit passcode to secure your account',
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
                            if (_error != null) ...[
                              const SizedBox(height: 12),
                              Semantics(
                                liveRegion: true,
                                child: Text(
                                  _error!,
                                  key: const ValueKey(
                                    'passcode-setup-feedback',
                                  ),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: 'Geist',
                                    fontSize: 14,
                                    height: 1.4,
                                    color:
                                        _failed || (!_saved && _error != null)
                                        ? Brand.error
                                        : const Color(0xFFC8C8C9),
                                  ),
                                ),
                              ),
                            ],
                            if ((_failed || _saved) && !_busy && !_sessionLost)
                              TextButton(
                                onPressed: _retry,
                                style: TextButton.styleFrom(
                                  foregroundColor: Brand.primary,
                                  minimumSize: const Size(48, 48),
                                ),
                                child: Text(
                                  _saved ? 'Continue' : 'Retry Setup',
                                  style: const TextStyle(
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
                                    key: ValueKey('passcode-dot-$index'),
                                    width: 16.08,
                                    height: 16.08,
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: index < count
                                          ? Brand.primary
                                          : Colors.transparent,
                                      border: Border.all(
                                        width: 1,
                                        color: index < count
                                            ? Brand.primary
                                            : const Color(0xFFC8C8C9),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            if (_busy) ...[
                              const SizedBox(height: 12),
                              Semantics(
                                liveRegion: true,
                                child: Text(
                                  _failed
                                      ? 'Checking saved passcode…'
                                      : _saved
                                      ? 'Finishing setup…'
                                      : 'Saving passcode…',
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
                                                ? 'passcode-key-delete'
                                                : 'passcode-key-$digit',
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
                                                    SizedBox.square(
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
class _SetupGlow extends CustomPainter {
  const _SetupGlow();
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
  bool shouldRepaint(covariant _SetupGlow oldDelegate) => false;
}

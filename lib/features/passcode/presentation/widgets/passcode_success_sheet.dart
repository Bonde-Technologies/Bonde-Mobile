import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';

enum PasscodeSheetResult { continuePressed, dismissed }

/// A saved passcode remains saved regardless of how its receipt is dismissed.
class PasscodeSuccessSheet extends StatefulWidget {
  const PasscodeSuccessSheet({super.key});

  /// Null means the receipt lost its visible owner. Never hand off that intent.
  static Future<PasscodeSheetResult?> show(BuildContext context) async {
    final owner = ModalRoute.of(context);
    final key = GlobalKey<_PasscodeSuccessSheetState>();
    TransitionRoute<PasscodeSheetResult>? route;
    final result = await showModalBottomSheet<PasscodeSheetResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0xBF141313),
      constraints: const BoxConstraints(maxWidth: 600),
      routeSettings: const RouteSettings(name: 'passcode-success'),
      builder: (sheetContext) {
        route =
            ModalRoute.of(sheetContext)
                as TransitionRoute<PasscodeSheetResult>?;
        return PasscodeSuccessSheet(key: key);
      },
    );
    final state = key.currentState;
    await route?.completed;
    if ((state?._abandoned ?? true) ||
        !context.mounted ||
        !(owner?.isCurrent ?? true)) {
      return null;
    }
    return result ?? PasscodeSheetResult.dismissed;
  }

  @override
  State<PasscodeSuccessSheet> createState() => _PasscodeSuccessSheetState();
}

class _PasscodeSuccessSheetState extends State<PasscodeSuccessSheet>
    with WidgetsBindingObserver {
  bool _settled = false, _abandoned = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (!_settled && route != null && route.isActive && !route.isCurrent) {
      _abandoned = true;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _abandoned = true;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _settle(PasscodeSheetResult result) {
    if (!mounted || _settled || !(ModalRoute.of(context)?.isCurrent ?? false)) {
      return;
    }
    setState(() => _settled = true);
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final bottom =
        16.0 +
        math.max(
          MediaQuery.viewPaddingOf(context).bottom,
          MediaQuery.paddingOf(context).bottom,
        );
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: DecoratedBox(
        key: const ValueKey('passcode-success-surface'),
        decoration: const BoxDecoration(
          color: Color(0xFF1B1B1D),
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          border: Border(top: BorderSide(color: Color(0xFF1F1F24))),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: IconButton(
                    key: const ValueKey('passcode-sheet-close'),
                    tooltip: 'Close passcode success',
                    padding: EdgeInsets.zero,
                    onPressed: _settled
                        ? null
                        : () => _settle(PasscodeSheetResult.dismissed),
                    icon: Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0x14FFFFFF),
                        ),
                        child: const Icon(
                          Icons.close,
                          size: 18,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Flexible(
              fit: FlexFit.loose,
              child: SingleChildScrollView(
                key: const ValueKey('passcode-success-scroll'),
                padding: EdgeInsets.fromLTRB(16, 14, 16, bottom),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: _SuccessBadge()),
                    const SizedBox(height: 16),
                    Semantics(
                      header: true,
                      liveRegion: true,
                      child: const Text(
                        "You're All Set",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Geist',
                          fontSize: 28,
                          height: 36 / 28,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Your passcode has been created. Use it to protect your account '
                      'every time you log in, and approve transactions.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Geist',
                        fontSize: 15,
                        height: 20 / 15,
                        color: Color(0xFFC8C8C9),
                      ),
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      key: const ValueKey('passcode-success-continue'),
                      onPressed: _settled
                          ? null
                          : () => _settle(PasscodeSheetResult.continuePressed),
                      style: FilledButton.styleFrom(
                        backgroundColor: Brand.primary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 56),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 16,
                        ),
                        shape: const StadiumBorder(),
                        textStyle: const TextStyle(
                          fontFamily: 'Geist',
                          fontSize: 16,
                          height: 24 / 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      child: const Text(
                        'Continue',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SuccessBadge extends StatelessWidget {
  const _SuccessBadge();
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 88,
    height: 88,
    child: Center(
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Brand.primary,
          border: Border.all(color: const Color(0xFFB93C0C), width: 2),
          boxShadow: const [
            BoxShadow(color: Color(0x1FFF5000), spreadRadius: 8),
            BoxShadow(color: Color(0x14FF5000), spreadRadius: 16),
          ],
        ),
        child: const Icon(Icons.check_rounded, size: 30, color: Colors.white),
      ),
    ),
  );
}

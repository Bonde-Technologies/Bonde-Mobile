import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/services/biometric_outcome.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/bonde_heading.dart';

/// A result is settled once, irrespective of primary/close/barrier/Back/drag.
enum BiometricSheetResult { primary, dismissed }

class BiometricResultBottomSheet extends StatefulWidget {
  const BiometricResultBottomSheet({
    super.key,
    required this.isSuccess,
    required this.onPrimaryAction,
    this.issue,
    this.onPrimaryIntent,
    this.message,
    this.action,
  });
  final BiometricIssue? issue;
  final String? message, action;
  final bool isSuccess;
  final VoidCallback onPrimaryAction;
  final VoidCallback? onPrimaryIntent;

  /// Completion and the primary callback wait until the dismissal animation
  /// finishes. The callback is discarded if the presenter is disposed or covered.
  static Future<BiometricSheetResult?> show(
    BuildContext context, {
    required bool isSuccess,
    required VoidCallback onPrimaryAction,
    BiometricIssue? issue,
    VoidCallback? onPrimaryIntent,
    String? message,
    String? action,
  }) async {
    final ownerRoute = ModalRoute.of(context);
    TransitionRoute<BiometricSheetResult>? sheetRoute;
    final result = await showModalBottomSheet<BiometricSheetResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      // Figma dims its underlying content to 25%. Tinting with the base color
      // preserves the app background while leaving the relevant scan visible.
      barrierColor: const Color(0xBF141313),
      constraints: const BoxConstraints(maxWidth: 600),
      routeSettings: const RouteSettings(name: 'biometric-result'),
      builder: (sheetContext) {
        sheetRoute =
            ModalRoute.of<BiometricSheetResult>(sheetContext)
                as TransitionRoute<BiometricSheetResult>?;
        return BiometricResultBottomSheet(
          isSuccess: isSuccess,
          issue: issue,
          message: message,
          action: action,
          onPrimaryIntent: () {
            if (context.mounted) onPrimaryIntent?.call();
          },
          onPrimaryAction: () {
            if (context.mounted && (ownerRoute?.isCurrent ?? true)) {
              onPrimaryAction();
            }
          },
        );
      },
    );
    await sheetRoute?.completed;
    return result ?? BiometricSheetResult.dismissed;
  }

  @override
  State<BiometricResultBottomSheet> createState() =>
      _BiometricResultBottomSheetState();
}

class _BiometricResultBottomSheetState
    extends State<BiometricResultBottomSheet> {
  bool _settled = false;
  Future<void> _settle(BiometricSheetResult result) async {
    if (!mounted || _settled) return;
    final route = ModalRoute.of(context);
    // A stale callback must not pop a covering route or the underlying scan.
    if (route == null || !route.isCurrent) return;
    final callback = widget.onPrimaryAction;
    setState(() => _settled = true);
    if (result == BiometricSheetResult.primary) widget.onPrimaryIntent?.call();
    Navigator.of(context).pop(result);
    await route.completed;
    if (result == BiometricSheetResult.primary) callback();
  }

  @override
  Widget build(BuildContext context) {
    final success = widget.isSuccess;
    final bottom =
        11.0 +
        math.max(
          MediaQuery.viewPaddingOf(context).bottom,
          MediaQuery.paddingOf(context).bottom,
        );
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: DecoratedBox(
        key: const ValueKey('biometric-result-surface'),
        decoration: const BoxDecoration(
          color: Color(0xFF1B1B1D),
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          border: Border(top: BorderSide(color: Color(0xFF1F1F24))),
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: IconButton(
                      key: const ValueKey('biometric-sheet-close'),
                      tooltip: 'Close result',
                      padding: EdgeInsets.zero,
                      onPressed: _settled
                          ? null
                          : () => unawaited(
                              _settle(BiometricSheetResult.dismissed),
                            ),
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
                  key: const ValueKey('biometric-result-scroll'),
                  padding: EdgeInsets.fromLTRB(16, 14, 16, bottom),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: widget.issue?.neutral == true
                            ? const Icon(
                                Icons.info_outline,
                                size: 64,
                                color: Brand.primary,
                              )
                            : _ResultBadge(success: success),
                      ),
                      const SizedBox(height: 16),
                      ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 140),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Semantics(
                              header: true,
                              liveRegion: true,
                              child: BondeHeading(
                                widget.issue?.title ??
                                    (success
                                        ? 'Biometrics Enabled'
                                        : 'Biometrics Failed'),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontFamily: 'Geist',
                                  fontSize: 28,
                                  height: 36 / 28,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              widget.message ??
                                  widget.issue?.message ??
                                  (success
                                      ? 'Bonde biometric verification setup is complete. You can now use biometric authentication to lock your app, confirm transactions, and verify account security.'
                                      : "We couldn't recognize your biometric profile. Please make sure your camera or sensors are clear of dirt, and that your scanning area has enough ambient light."),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontFamily: 'Geist',
                                fontSize: 15,
                                height: 1.5,
                                fontWeight: FontWeight.w400,
                                color: Color(0xFF8E8E93),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (success) ...[
                        const SizedBox(height: 16),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: const Color(0x0EFFFFFF),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0x12FFFFFF)),
                          ),
                          child: const Padding(
                            padding: EdgeInsets.all(16),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.lock_outline,
                                  size: 18,
                                  color: Brand.primary,
                                ),
                                SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Biometrics active for secure transactions',
                                    style: TextStyle(
                                      fontFamily: 'Geist',
                                      fontSize: 14,
                                      height: 18 / 14,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      FilledButton(
                        key: const ValueKey('biometric-result-primary'),
                        onPressed: _settled
                            ? null
                            : () => unawaited(
                                _settle(BiometricSheetResult.primary),
                              ),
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
                            height: 1.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        child: Text(
                          widget.action ??
                              widget.issue?.action ??
                              (success ? 'Continue' : 'Retry'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResultBadge extends StatelessWidget {
  const _ResultBadge({required this.success});
  final bool success;
  @override
  Widget build(BuildContext context) {
    final glow = success ? Brand.primary : const Color(0xFFB03737);
    return ExcludeSemantics(
      child: SizedBox(
        key: const ValueKey('biometric-result-badge'),
        width: 84.96,
        height: 84.96,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: glow.withValues(alpha: .102),
              ),
            ),
            Container(
              width: 66.08,
              height: 66.08,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: glow.withValues(alpha: .20),
              ),
            ),
            Container(
              key: const ValueKey('biometric-result-core'),
              width: 51.92,
              height: 51.92,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: success ? Brand.primary : const Color(0xFFCF142B),
              ),
              child: Center(
                child: CustomPaint(
                  size: const Size(25.96, 25.96),
                  painter: _BadgeGlyph(success),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BadgeGlyph extends CustomPainter {
  const _BadgeGlyph(this.success);
  final bool success;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 3.54
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    if (success) {
      canvas.drawPath(
        Path()
          ..moveTo(4.33, 13)
          ..lineTo(10.05, 18.39)
          ..lineTo(21.63, 6.49),
        paint,
      );
    } else {
      canvas.drawLine(
        const Offset(7.08, 7.08),
        const Offset(18.88, 18.88),
        paint,
      );
      canvas.drawLine(
        const Offset(18.88, 7.08),
        const Offset(7.08, 18.88),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BadgeGlyph old) => old.success != success;
}

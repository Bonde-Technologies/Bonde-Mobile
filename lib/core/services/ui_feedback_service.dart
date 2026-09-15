import 'dart:async';

import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:injectable/injectable.dart';

import '../config/app_globals.dart';
import '../theme/app_palette.dart';
import '../widgets/bonde_snackbar.dart';

/// Single entry point for app feedback: toasts, snackbars, dialogs, sheets
/// and a global loading overlay. Works outside the widget tree via the global
/// navigator/scaffold messenger keys.
@lazySingleton
class UiFeedbackService {
  /// Lightweight transient toast (fires regardless of context).
  void showToast(
    String message, {
    FeedbackType type = FeedbackType.info,
  }) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: Brand.surfaceContainerHigh,
      textColor: Brand.onSurface,
      fontSize: 14,
    );
  }

  /// Rich floating snackbar backed by [BondeSnackBar].
  void showSnackBar(
    String message, {
    FeedbackType type = FeedbackType.info,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final messenger = AppGlobals.scaffoldMessengerKey.currentState;
    if (messenger == null) return;

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 3),
          backgroundColor: Colors.transparent,
          elevation: 0,
          padding: const EdgeInsets.all(8),
          content: BondeSnackBar(
            message: message,
            type: type,
            actionLabel: actionLabel,
            onAction: onAction,
          ),
        ),
      );
  }

  Future<void> showAppDialog({
    required String title,
    required String message,
    FeedbackType type = FeedbackType.info,
    String confirmLabel = 'OK',
    VoidCallback? onConfirm,
    String? cancelLabel,
    VoidCallback? onCancel,
  }) async {
    final navigator = AppGlobals.navigatorKey.currentContext;
    if (navigator == null) return;

    final confirm = await showDialog<bool>(
      context: navigator,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: <Widget>[
          if (cancelLabel != null)
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(cancelLabel),
            ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );

    if (confirm == true) onConfirm?.call();
  }

  Future<T?> showBottomSheet<T>(WidgetBuilder builder) {
    final navigator = AppGlobals.navigatorKey.currentState;
    if (navigator == null) return Future.value(null);
    return showModalBottomSheet<T>(
      context: navigator.context,
      isScrollControlled: true,
      builder: builder,
    );
  }

  // --- Global loading overlay ------------------------------------------------

  OverlayEntry? _loadingEntry;

  void showLoading() {
    final navigator = AppGlobals.navigatorKey.currentState;
    if (navigator == null || _loadingEntry != null) return;

    _loadingEntry = OverlayEntry(
      builder: (_) => const _LoadingMask(),
    );
    navigator.overlay?.insert(_loadingEntry!);
  }

  void hideLoading() {
    _loadingEntry?.remove();
    _loadingEntry = null;
  }
}

class _LoadingMask extends StatelessWidget {
  const _LoadingMask();

  @override
  Widget build(BuildContext context) => Positioned.fill(
      child: ColoredBox(
        color: Colors.black.withValues(alpha: 0.35),
        child: const Center(
          child: CircularProgressIndicator(),
        ),
      ),
    );
}
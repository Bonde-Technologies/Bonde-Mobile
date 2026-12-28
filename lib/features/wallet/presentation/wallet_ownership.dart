import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/widgets/bonde_scaffold.dart';
import '../../../core/widgets/error_view.dart';
import '../../approvals/presentation/approval_action_owner.dart';

/// Reads may finish behind a known destination, but cannot cross sessions.
mixin WalletOwnedState<T extends StatefulWidget> on State<T> {
  late final ApprovalSessionLease walletLease;
  StreamSubscription<dynamic>? _walletSession;
  int _walletRead = 0;
  bool _walletRetired = false;
  bool get walletOwned => mounted && !_walletRetired && walletLease.active;
  int beginWalletRead() => ++_walletRead;
  bool walletReadCurrent(int request) => walletOwned && request == _walletRead;
  @override
  void initState() {
    super.initState();
    walletLease = ApprovalSessionLease(context);
    _walletSession = walletLease.changes?.listen((_) {
      if (!walletLease.active) {
        _walletRead++;
        if (mounted) setState(() => _walletRetired = true);
      }
    });
  }

  @override
  void dispose() {
    _walletRead++;
    _walletSession?.cancel();
    super.dispose();
  }
}

class WalletSessionGuard extends StatefulWidget {
  const WalletSessionGuard({super.key, required this.child});
  final Widget child;
  @override
  State<WalletSessionGuard> createState() => _WalletSessionGuardState();
}

class _WalletSessionGuardState extends State<WalletSessionGuard>
    with WalletOwnedState<WalletSessionGuard> {
  @override
  Widget build(BuildContext context) => walletOwned
      ? widget.child
      : const SingleChildScrollView(
          child: ErrorView(
            message: 'Your wallet session changed. Reopen Wallet to continue.',
          ),
        );
}

class WalletScaffold extends StatelessWidget {
  const WalletScaffold({
    super.key,
    required this.body,
    this.title,
    this.showBack = true,
    this.actions = const [],
  });
  final Widget body;
  final String? title;
  final bool showBack;
  final List<Widget> actions;
  @override
  Widget build(BuildContext context) => BondeScaffold(
    title: title,
    showBack: showBack,
    actions: actions,
    body: WalletSessionGuard(child: body),
  );
}

final _walletNavigation = Expando<bool>('Wallet navigation');
Future<T?> ownedWalletNavigate<T>(
  BuildContext context,
  Future<T?> Function() open, {
  FutureOr<void> Function()? onReturn,
}) async {
  final route = ModalRoute.of(context);
  if (route != null && _walletNavigation[route] == true) return null;
  if (route != null) _walletNavigation[route] = true;
  final owner = ApprovalActionOwner(context);
  try {
    if (!owner.active) return null;
    final value = await owner.navigate(open);
    if (!owner.active) return null;
    await onReturn?.call();
    return value;
  } finally {
    owner.dispose();
    if (route != null) _walletNavigation[route] = false;
  }
}

Future<T?> ownedWalletPush<T>(BuildContext context, Widget screen) =>
    ownedWalletNavigate<T>(
      context,
      () => Navigator.of(
        context,
      ).push<T>(MaterialPageRoute(builder: (_) => screen)),
    );

/// Failure content remains reachable in a short window or at large text sizes.
class WalletErrorView extends StatelessWidget {
  const WalletErrorView({
    super.key,
    required this.message,
    this.onRetry,
    this.compact = false,
  });
  final String message;
  final VoidCallback? onRetry;
  final bool compact;
  @override
  Widget build(BuildContext context) => compact
      ? ErrorView(message: message, onRetry: onRetry, compact: true)
      : SingleChildScrollView(
          child: ErrorView(message: message, onRetry: onRetry),
        );
}

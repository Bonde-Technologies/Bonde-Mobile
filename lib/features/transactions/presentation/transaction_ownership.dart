import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/widgets/bonde_scaffold.dart';
import '../../../core/widgets/error_view.dart';
import '../../approvals/presentation/approval_action_owner.dart';

/// Reads may finish behind a known destination, but cannot cross sessions.
mixin TransactionOwnedState<T extends StatefulWidget> on State<T> {
  late final ApprovalSessionLease transactionLease;
  StreamSubscription<dynamic>? _transactionSession;
  int _transactionRead = 0;
  bool _transactionRetired = false;
  bool get transactionOwned =>
      mounted && !_transactionRetired && transactionLease.active;
  int beginTransactionRead() => ++_transactionRead;
  bool transactionReadCurrent(int request) =>
      transactionOwned && request == _transactionRead;
  @override
  void initState() {
    super.initState();
    transactionLease = ApprovalSessionLease(context);
    _transactionSession = transactionLease.changes?.listen((_) {
      if (!transactionLease.active) {
        _transactionRead++;
        if (mounted) setState(() => _transactionRetired = true);
      }
    });
  }

  @override
  void dispose() {
    _transactionRead++;
    _transactionSession?.cancel();
    super.dispose();
  }
}

class TransactionSessionGuard extends StatefulWidget {
  const TransactionSessionGuard({super.key, required this.child});
  final Widget child;
  @override
  State<TransactionSessionGuard> createState() =>
      _TransactionSessionGuardState();
}

class _TransactionSessionGuardState extends State<TransactionSessionGuard>
    with TransactionOwnedState<TransactionSessionGuard> {
  @override
  Widget build(BuildContext context) => transactionOwned
      ? widget.child
      : const SingleChildScrollView(
          child: ErrorView(
            message: 'Your session changed. Reopen Transactions to continue.',
          ),
        );
}

class TransactionScaffold extends StatelessWidget {
  const TransactionScaffold({
    super.key,
    required this.body,
    this.title,
    this.showBack = true,
    this.actions = const [],
    this.titleStyle,
    this.toolbarHeight = kToolbarHeight,
    this.leading,
    this.background,
    this.centerTitle = true,
  });
  final Widget body;
  final String? title;
  final bool showBack;
  final List<Widget> actions;
  final TextStyle? titleStyle;
  final double toolbarHeight;
  final Widget? leading, background;
  final bool centerTitle;
  @override
  Widget build(BuildContext context) => BondeScaffold(
    title: title,
    titleStyle: titleStyle,
    toolbarHeight: toolbarHeight,
    leading: leading,
    background: background,
    centerTitle: centerTitle,
    showBack: showBack,
    actions: actions,
    body: TransactionSessionGuard(child: body),
  );
}

final _transactionNavigation = Expando<bool>('Transaction navigation');
Future<T?> ownedTransactionNavigate<T>(
  BuildContext context,
  Future<T?> Function() open, {
  FutureOr<void> Function()? onReturn,
}) async {
  final route = ModalRoute.of(context);
  if (route != null && _transactionNavigation[route] == true) return null;
  if (route != null) _transactionNavigation[route] = true;
  final owner = ApprovalActionOwner(context);
  try {
    if (!owner.active) return null;
    final value = await owner.navigate(open);
    if (!owner.active) return null;
    await onReturn?.call();
    return value;
  } finally {
    owner.dispose();
    if (route != null) _transactionNavigation[route] = false;
  }
}

Future<T?> ownedTransactionPush<T>(BuildContext context, Widget screen) =>
    ownedTransactionNavigate<T>(
      context,
      () => Navigator.of(
        context,
      ).push<T>(MaterialPageRoute(builder: (_) => screen)),
    );

/// Failure content remains reachable in a short window or at large text sizes.
class TransactionErrorView extends StatelessWidget {
  const TransactionErrorView({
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

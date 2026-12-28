import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../approvals/presentation/approval_action_owner.dart';
import '../../auth/presentation/session_cubit.dart';
import '../data/profile_request_scope.dart';

final _actionKey = Object();
final _running = Expando<bool>('Profile action');
ApprovalActionOwner? get profileAction =>
    Zone.current[_actionKey] as ApprovalActionOwner?;

Future<void> runProfileAction(
  BuildContext context,
  FutureOr<void> Function() action,
) async {
  final route = ModalRoute.of(context);
  if (route != null && _running[route] == true) return;
  if (route != null) _running[route] = true;
  final owner = ApprovalActionOwner(context);
  try {
    if (!owner.active) return;
    await runZoned(
      () => ProfileRequestScope(
        () => owner.active,
        account: owner.account,
      ).run(() async => await action()),
      zoneValues: {_actionKey: owner},
    );
  } on ProfileRequestRetired {
    // A response may already have reached the server. Reopen to reconcile it;
    // an old route must never continue the operation under another account.
  } finally {
    owner.dispose();
    if (route != null) _running[route] = false;
  }
}

Future<T?> profileNavigate<T>(
  BuildContext context,
  Future<T?> Function() open,
) async {
  final current = profileAction;
  if (current != null) return current.navigate(open);
  final owner = ApprovalActionOwner(context);
  try {
    return await owner.navigate(open);
  } finally {
    owner.dispose();
  }
}

Future<T?> profilePush<T>(BuildContext context, String path) =>
    profileNavigate(context, () => context.push<T>(path));

SessionCubit? profileSession(BuildContext context) {
  try {
    return context.read<SessionCubit>();
  } on ProviderNotFoundException {
    return null;
  }
}

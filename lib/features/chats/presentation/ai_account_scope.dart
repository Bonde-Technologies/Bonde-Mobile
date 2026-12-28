import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/models/session_state.dart';
import '../../../core/widgets/bonde_scaffold.dart';
import '../../auth/presentation/session_cubit.dart';
import 'ai_action_owner.dart';
import 'widgets/ai_checkout_widgets.dart';

/// Read-only history and child routes belong to their opening account too.
/// Removing the child retires its state, timers and pending UI continuations.
class AiAccountScope extends StatefulWidget {
  const AiAccountScope({
    super.key,
    required this.child,
    this.page = false,
    this.lease,
  });
  final Widget child;
  final bool page;
  final AiSessionLease? lease;
  @override
  State<AiAccountScope> createState() => _AiAccountScopeState();
}

class _AiAccountScopeState extends State<AiAccountScope> {
  AiSessionLease? _lease;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _lease ??= widget.lease ?? AiSessionLease(context);
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<SessionCubit, SessionState>(
    builder: (context, _) {
      if (_lease!.active) return widget.child;
      const message = AiPanel(
        child: Text('Your session changed. Reopen this screen to continue.'),
      );
      return widget.page
          ? const BondeScaffold(
              title: 'Session changed',
              body: SingleChildScrollView(
                padding: EdgeInsets.all(16),
                child: message,
              ),
            )
          : message;
    },
  );
}

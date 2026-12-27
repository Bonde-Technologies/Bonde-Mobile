import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../features/auth/presentation/session_cubit.dart';
import '../models/session_state.dart';

/// Indexed tab navigators can outlive an account or lock epoch. Keep the tab
/// navigator, but give its screen a fresh state instead of a retired lease.
class SessionBranch extends StatelessWidget {
  const SessionBranch({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => BlocBuilder<SessionCubit, SessionState>(
    builder: (context, state) {
      final session = context.read<SessionCubit>();
      final account = state is SessionAuthenticated ? state.user?.id : null;
      return KeyedSubtree(
        key: ValueKey((session, account, session.enrollmentRevision)),
        child: child,
      );
    },
  );
}

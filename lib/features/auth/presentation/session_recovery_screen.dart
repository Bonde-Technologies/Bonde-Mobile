import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/widgets/bonde_scaffold.dart';
import '../../../core/widgets/bonde_screen_background.dart';
import '../../../core/widgets/error_view.dart';
import 'session_cubit.dart';

/// Terminal state for a session that is valid but unreadable.
///
/// The onboarding gates are derived from the profile, so a session that cannot
/// be hydrated cannot be safely admitted to the shell. Guessing the flags would
/// either drop the user into the dashboard with no passcode or push a
/// fully-onboarded user back through setup, so the session is held here until a
/// retry succeeds. Tokens are untouched — [SessionCubit.restoreSession] re-reads
/// them and re-runs hydration.
class SessionRecoveryScreen extends StatelessWidget {
  const SessionRecoveryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.read<SessionCubit>();

    return BondeScaffold(
      showBack: false,
      background: const BondeBlurBackground(),
      body: ErrorView(
        message:
            "We couldn't load your account. Check your connection and try "
            'again.',
        onRetry: () => session.restoreSession(),
      ),
    );
  }
}

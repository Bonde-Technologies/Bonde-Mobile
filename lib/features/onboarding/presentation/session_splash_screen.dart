import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/models/session_state.dart';
import '../../../core/router/app_routes.dart';
import '../../auth/presentation/session_cubit.dart';
import 'splash_screen.dart';

/// Keeps the completed branding visible while session restoration is pending.
/// The normal router guards still decide the destination for signed-in users.
class SessionSplashScreen extends StatefulWidget {
  const SessionSplashScreen({super.key});

  @override
  State<SessionSplashScreen> createState() => _SessionSplashScreenState();
}

class _SessionSplashScreenState extends State<SessionSplashScreen> {
  bool _entranceFinished = false;
  bool _continued = false;

  void _continueWhenReady() {
    if (!mounted || !_entranceFinished || _continued) return;
    if (context.read<SessionCubit>().state is SessionUnknown) return;
    _continued = true;
    context.go(AppRoutes.onboarding);
  }

  @override
  Widget build(BuildContext context) =>
      BlocListener<SessionCubit, SessionState>(
        listener: (_, _) => _continueWhenReady(),
        child: SplashScreen(
          onFinished: () {
            _entranceFinished = true;
            _continueWhenReady();
          },
        ),
      );
}

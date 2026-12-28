import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/di.dart';
import '../../../core/models/session_state.dart';
import '../../../core/network/api_client.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/services/biometric_enrollment_recovery.dart';
import '../../../core/services/biometric_service.dart';
import '../../../core/theme/app_palette.dart';
import '../../auth/presentation/session_cubit.dart';
import 'biometric_enrollment_scope.dart';

/// Surfaces durable progress after restore/unlock without replaying native
/// authorization or changing navigation until the user chooses to resume.
class BiometricRecoveryBanner extends StatefulWidget {
  const BiometricRecoveryBanner({
    super.key,
    required this.session,
    required this.router,
    required this.child,
  });
  final SessionCubit session;
  final GoRouter router;
  final Widget child;
  @override
  State<BiometricRecoveryBanner> createState() =>
      _BiometricRecoveryBannerState();
}

class _BiometricRecoveryBannerState extends State<BiometricRecoveryBanner>
    with WidgetsBindingObserver {
  StreamSubscription<SessionState>? subscription;
  bool pending = false;
  int generation = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    subscription = widget.session.stream.listen((_) => refresh());
    BiometricEnrollmentRecovery.changes.addListener(refresh);
    widget.router.routeInformationProvider.addListener(refresh);
    WidgetsBinding.instance.addPostFrameCallback((_) => refresh());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refresh();
  }

  Future<void> refresh() async {
    if (!mounted) return;
    final version = ++generation;
    final state = widget.session.state;
    final home =
        widget.router.routeInformationProvider.value.uri.path == AppRoutes.home;
    if (!home ||
        state is! SessionAuthenticated ||
        state.user == null ||
        state.passcodeSet != true ||
        !state.passcodeUnlocked) {
      setState(() => pending = false);
      return;
    }
    try {
      final recovery = enrollmentFor(
        context,
        getIt<BiometricService>(),
        getIt<ApiClient>(),
      );
      final record = await recovery.pending();
      if (mounted && version == generation) {
        setState(() => pending = record != null);
      }
    } catch (_) {
      // A storage failure needs the same visible recovery entry; never grant
      // biometric access or hide the rest of the app because a journal is unreadable.
      if (mounted && version == generation) setState(() => pending = true);
    }
  }

  @override
  void dispose() {
    generation++;
    WidgetsBinding.instance.removeObserver(this);
    subscription?.cancel();
    BiometricEnrollmentRecovery.changes.removeListener(refresh);
    widget.router.routeInformationProvider.removeListener(refresh);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      if (pending)
        Material(
          color: const Color(0xFF1B1B1D),
          child: SafeArea(
            bottom: false,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * .35,
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  children: [
                    const Text(
                      'Biometric setup needs attention',
                      style: TextStyle(color: Colors.white, fontSize: 14),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: Brand.primary,
                        minimumSize: const Size(48, 44),
                      ),
                      onPressed: () => widget.router.go(AppRoutes.biometrics),
                      child: const Text('Review Setup'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      Expanded(
        child: pending
            ? MediaQuery.removePadding(
                context: context,
                removeTop: true,
                child: widget.child,
              )
            : widget.child,
      ),
    ],
  );
}

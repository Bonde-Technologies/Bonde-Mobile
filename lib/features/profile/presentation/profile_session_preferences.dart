import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/config/app_lock_policy.dart';
import '../../../core/di/di.dart';
import '../../../core/models/session_state.dart';
import '../../../core/network/api_client.dart';
import '../../../core/notifications/push_session_sync.dart';
import '../../../core/services/biometric_service.dart';
import '../../../core/theme/theme_cubit.dart';
import '../../auth/presentation/session_cubit.dart';
import '../data/profile_repository.dart';
import 'profile_preferences.dart';

/// Applies the current account's cached settings, then refreshes them quietly.
/// The inactivity timer is reset by interaction and never runs for a locked session.
class ProfileSessionPreferences extends StatefulWidget {
  const ProfileSessionPreferences({super.key, required this.child});
  final Widget child;
  @override
  State<ProfileSessionPreferences> createState() =>
      _ProfileSessionPreferencesState();
}

class _ProfileSessionPreferencesState extends State<ProfileSessionPreferences>
    with WidgetsBindingObserver {
  StreamSubscription<SessionState>? subscription;
  Timer? timer;
  DateTime? backgrounded;
  String? userId;
  int? sessionRevision;
  bool resumed = true;
  int generation = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ProfilePreferences.instance.addListener(settingsChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final session = context.read<SessionCubit>();
      subscription = session.stream.listen(sessionChanged);
      sessionChanged(session.state);
    });
  }

  Future<void> sessionChanged(SessionState state) async {
    final id = state is SessionAuthenticated ? state.user?.id : null;
    final revision = context.read<SessionCubit>().enrollmentRevision;
    if (id != userId || sessionRevision != revision) {
      sessionRevision = revision;
      userId = id;
      final request = ++generation;
      await ProfilePreferences.instance.bind(id);
      if (!mounted || request != generation) return;
      await getIt<PushSessionSync>().stop();
      if (!mounted || request != generation) return;
      if (id != null) {
        if (ProfilePreferences.instance.value['pushEnabled'] != false) {
          unawaited(getIt<PushSessionSync>().start());
        }
        try {
          final cacheRevision = ProfilePreferences.instance.revision;
          final settings = await ProfileRepository(
            getIt<ApiClient>(),
          ).get('/profile/preferences');
          if (mounted &&
              request == generation &&
              cacheRevision == ProfilePreferences.instance.revision) {
            await ProfilePreferences.instance.update(settings);
          }
        } catch (_) {
          /* Cached settings remain usable offline. */
        }
      } else {
        unawaited(getIt<PushSessionSync>().stop());
        if (mounted) context.read<ThemeCubit>().setDark();
      }
    }
    resetTimer();
  }

  void settingsChanged() {
    if (!mounted) return;
    context.read<ThemeCubit>().setMode(
      '${ProfilePreferences.instance.value['theme'] ?? 'dark'}',
    );
    resetTimer();
  }

  int get seconds =>
      ProfilePreferences.instance.value['autoLockSeconds'] as int? ?? 60;
  void resetTimer() {
    timer?.cancel();
    if (!mounted || !resumed || seconds == 0 || sessionLockDisabledForTesting) {
      return;
    }
    final state = context.read<SessionCubit>().state;
    if (state is SessionAuthenticated &&
        state.passcodeSet == true &&
        state.passcodeUnlocked) {
      timer = Timer(Duration(seconds: seconds), () {
        if (BiometricService.isAuthenticating) {
          resetTimer();
        } else {
          context.read<SessionCubit>().lockPasscodeForInactivity();
        }
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      resumed = false;
      backgrounded = BiometricService.isAuthenticating ? null : DateTime.now();
      timer?.cancel();
    } else if (state == AppLifecycleState.resumed) {
      resumed = true;
      final since = backgrounded;
      backgrounded = null;
      if (!sessionLockDisabledForTesting &&
          seconds > 0 &&
          since != null &&
          DateTime.now().difference(since).inSeconds >= seconds) {
        context.read<SessionCubit>().lockPasscodeForInactivity();
      }
      resetTimer();
    }
  }

  @override
  void dispose() {
    generation++;
    timer?.cancel();
    subscription?.cancel();
    ProfilePreferences.instance.removeListener(settingsChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => resetTimer(),
    onPointerMove: (_) => resetTimer(),
    child: Focus(
      onKeyEvent: (_, _) {
        resetTimer();
        return KeyEventResult.ignored;
      },
      child: widget.child,
    ),
  );
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/models/session_state.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/network/dio_provider.dart';
import 'package:bonde/core/notifications/push_message_listener.dart';
import 'package:bonde/core/notifications/push_session_sync.dart';
import 'package:bonde/core/router/app_router.dart';
import 'package:bonde/core/services/app_processing.dart';
import 'package:bonde/core/services/connectivity_cubit.dart';
import 'package:bonde/core/storage/token_storage.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/theme/theme_cubit.dart';
import 'package:bonde/core/widgets/bonde_processing_overlay.dart';
import 'package:bonde/features/approvals/approval_center_cubit.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/biometrics/presentation/biometric_recovery_banner.dart';
import 'package:bonde/features/cards/cards_list_cubit.dart';
import 'package:bonde/features/notifications/notification_cubit.dart';
import 'package:bonde/features/profile/presentation/profile_session_preferences.dart';

/// Bonde application root.
///
/// Provides [SessionCubit], [ConnectivityCubit] and [ThemeCubit] at the top of
/// the tree and delegates routing to [GoRouter]. The router reads session
/// state via `BlocProvider.of<SessionCubit>`. Push token registration tracks
/// the session lifecycle; foreground pushes surface as banners.
///
/// Stateful rather than stateless on purpose: the session cubit and the router
/// are built once in `initState` and torn down in `dispose`. Constructing them
/// inside `build()` meant every rebuild allocated a second [SessionCubit] (each
/// one re-running the storage restore in its constructor) and leaked the
/// previous instance, which was never closed.
class BondeApp extends StatefulWidget {
  const BondeApp({super.key});

  @override
  State<BondeApp> createState() => _BondeAppState();
}

class _BondeAppState extends State<BondeApp> {
  late final SessionCubit _sessionCubit;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _sessionCubit = SessionCubit(
      tokenStorage: getIt<TokenStorage>(),
      apiClient: getIt<ApiClient>(),
    );

    // The refresh interceptor renews tokens but has no knowledge of the cubit.
    // These two callbacks are the only bridge between the network layer and
    // session state. Without the first, a failed refresh wiped secure storage
    // while the UI went on rendering as authenticated with no usable token.
    final dioProvider = getIt<DioProvider>();
    dioProvider.onSessionExpired = _sessionCubit.onSessionExpired;
    dioProvider.onTokensRefreshed = _sessionCubit.onTokensRefreshed;

    // Built once. Recreating the router on every theme change discarded the
    // navigation stack and re-ran the whole redirect from scratch.
    _router = createRouter(_sessionCubit);
    _router.routeInformationProvider.addListener(_processingRouteChanged);
    _processingRouteChanged();
  }

  void _processingRouteChanged() => AppProcessing.instance.setScope(
    _router.routeInformationProvider.value.uri.toString(),
  );

  @override
  void dispose() {
    _router.routeInformationProvider.removeListener(_processingRouteChanged);
    _router.dispose();
    getIt<DioProvider>().onSessionExpired = null;
    getIt<DioProvider>().onTokensRefreshed = null;
    _sessionCubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: <BlocProvider<dynamic>>[
      // `.value` deliberately does not close the cubit — this State owns it.
      BlocProvider<SessionCubit>.value(value: _sessionCubit),
      BlocProvider<ConnectivityCubit>(
        create: (_) => getIt<ConnectivityCubit>(),
      ),
      BlocProvider<ThemeCubit>(create: (_) => getIt<ThemeCubit>()),
    ],
    child: BlocListener<SessionCubit, SessionState>(
      listenWhen: (prev, curr) => prev.runtimeType != curr.runtimeType,
      listener: (context, state) {
        final sync = getIt<PushSessionSync>();
        switch (state) {
          case SessionAuthenticated():
            // ProfileSessionPreferences starts push after account-specific preferences load.
            break;
          case SessionLoggedOut():
          case SessionExpired():
            unawaited(sync.stop());
            if (getIt.isRegistered<CardsListCubit>()) {
              getIt<CardsListCubit>().reset();
            }
            if (getIt.isRegistered<NotificationCubit>()) {
              getIt<NotificationCubit>().reset();
            }
            if (getIt.isRegistered<ApprovalCenterCubit>()) {
              getIt<ApprovalCenterCubit>().reset();
            }
          default:
            break;
        }
      },
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, themeMode) => MaterialApp.router(
          title: 'Bonde',
          scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
          debugShowCheckedModeBanner: false,
          theme: BondeTheme.light(),
          darkTheme: BondeTheme.dark(),
          themeMode: themeMode,
          routerConfig: _router,
          builder: (context, child) => MediaQuery.withClampedTextScaling(
            // Accessibility: honor system text scaling but cap it so
            // layouts can't break from extreme fonts.
            minScaleFactor: 1.0,
            maxScaleFactor: 1.3,
            child: ProfileSessionPreferences(
              child: BondeProcessingOverlay(
                child: Stack(
                  children: [
                    BiometricRecoveryBanner(
                      session: _sessionCubit,
                      router: _router,
                      child: child!,
                    ),
                    const PushMessageListener(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

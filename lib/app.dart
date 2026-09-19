import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'core/config/app_globals.dart';
import 'core/di/di.dart';
import 'core/models/session_state.dart';
import 'core/network/api_client.dart';
import 'core/notifications/push_message_listener.dart';
import 'core/notifications/push_session_sync.dart';
import 'core/router/app_router.dart';
import 'core/services/connectivity_cubit.dart';
import 'core/storage/token_storage.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_cubit.dart';
import 'features/auth/presentation/session_cubit.dart';

/// Bonde application root.
///
/// Provides [SessionCubit], [ConnectivityCubit] and [ThemeCubit] at the top of
/// the tree and delegates routing to [GoRouter]. The router reads session
/// state via `BlocProvider.of<SessionCubit>`. Push token registration tracks
/// the session lifecycle; foreground pushes surface as banners.
class BondeApp extends StatelessWidget {
  const BondeApp({super.key});

  @override
  Widget build(BuildContext context) {
    final sessionCubit = SessionCubit(
      tokenStorage: getIt<TokenStorage>(),
      apiClient: getIt<ApiClient>(),
    );

    return MultiBlocProvider(
      providers: <BlocProvider<dynamic>>[
        BlocProvider<SessionCubit>.value(value: sessionCubit),
        BlocProvider<ConnectivityCubit>(create: (_) => getIt<ConnectivityCubit>()),
        BlocProvider<ThemeCubit>(create: (_) => getIt<ThemeCubit>()),
      ],
      child: BlocListener<SessionCubit, SessionState>(
        listenWhen: (prev, curr) => prev.runtimeType != curr.runtimeType,
        listener: (context, state) {
          final sync = getIt<PushSessionSync>();
          switch (state) {
            case SessionAuthenticated():
              unawaited(sync.start());
            case SessionLoggedOut():
            case SessionExpired():
              unawaited(sync.stop());
            default:
              break;
          }
        },
        child: Builder(
          builder: (context) {
            final router = createRouter(sessionCubit);
            return BlocBuilder<ThemeCubit, ThemeMode>(
              builder: (context, themeMode) => MaterialApp.router(
                title: 'Bonde',
                scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
                debugShowCheckedModeBanner: false,
                theme: BondeTheme.dark(),
                darkTheme: BondeTheme.dark(),
                themeMode: themeMode,
                routerConfig: router,
                builder: (context, child) => MediaQuery.withClampedTextScaling(
                  // Accessibility: honor system text scaling but cap it so
                  // layouts can't break from extreme fonts.
                  minScaleFactor: 1.0,
                  maxScaleFactor: 1.3,
                  child: Stack(
                    children: [
                      ?child,
                      const PushMessageListener(),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
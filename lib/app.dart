import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'core/config/app_globals.dart';
import 'core/di/di.dart';
import 'core/network/api_client.dart';
import 'core/router/app_router.dart';
import 'core/services/connectivity_cubit.dart';
import 'core/storage/token_storage.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/session_cubit.dart';

/// Bonde application root.
///
/// Provides [SessionCubit] and [ConnectivityCubit] at the top of the tree and
/// delegates routing to [GoRouter]. The router reads session state via
/// `BlocProvider.of<SessionCubit>`.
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
      ],
      child: Builder(
        builder: (context) {
          final router = createRouter(sessionCubit);
          return MaterialApp.router(
            title: 'Bonde',
            scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
            debugShowCheckedModeBanner: false,
            theme: BondeTheme.dark(),
            routerConfig: router,
          );
        },
      ),
    );
  }
}
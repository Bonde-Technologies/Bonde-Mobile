// ignore_for_file: comment_references

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../features/auth/presentation/session_cubit.dart';
import '../config/app_globals.dart';
import '../models/session_state.dart';
import '../widgets/loading_view.dart';
import 'session_refresh_adapter.dart';

/// Creates the application [GoRouter].
///
/// Wired in [BondeApp] via `BlocProvider<SessionCubit>`. The router reads
/// the session state at redirect-time to decide the initial route.
GoRouter createRouter(SessionCubit sessionCubit) {
  final adapter = SessionRefreshAdapter(sessionCubit);

  return GoRouter(
    navigatorKey: AppGlobals.navigatorKey,
    initialLocation: '/',
    refreshListenable: adapter,
    routes: _routes,
    redirect: (context, state) {
      final sessionState = sessionCubit.state;
      final isAuthRoute = state.matchedLocation.startsWith('/login') ||
          state.matchedLocation.startsWith('/register') ||
          state.matchedLocation.startsWith('/forgot-password') ||
          state.matchedLocation.startsWith('/reset-password');

      switch (sessionState) {
        case SessionUnknown():
          return state.matchedLocation == '/' ? null : '/';
        case SessionLoggedOut():
          return isAuthRoute ? null : '/login';
        case SessionAuthenticated():
          if (state.matchedLocation == '/' || state.matchedLocation == '/onboarding') {
            return '/app/home';
          }
          return null;
        case SessionExpired():
          return isAuthRoute ? null : '/login';
      }
    },
    errorBuilder: (context, state) => _ErrorScreen(route: state.uri.toString()),
  );
}

final List<RouteBase> _routes = [
  GoRoute(path: '/', builder: (_, _) => const _SplashScreen()),
  GoRoute(path: '/login', builder: (_, _) => const _LoginScreen()),
  GoRoute(path: '/register', builder: (_, _) => const _RegisterScreen()),
  GoRoute(path: '/verify-email', builder: (_, _) => const _VerifyEmailScreen()),
  GoRoute(path: '/forgot-password', builder: (_, _) => const _ForgotPasswordScreen()),
  GoRoute(path: '/reset-password', builder: (_, _) => const _ResetPasswordScreen()),
  GoRoute(path: '/onboarding', builder: (_, _) => const _OnboardingScreen()),
  StatefulShellRoute.indexedStack(
    builder: (_, _, navigationShell) => _AppShell(navigationShell: navigationShell),
    branches: [
      StatefulShellBranch(routes: [
        GoRoute(path: '/app/home', builder: (_, _) => const _HomeScreen()),
      ]),
      StatefulShellBranch(routes: [
        GoRoute(path: '/app/wallet', builder: (_, _) => const _WalletScreen()),
      ]),
      StatefulShellBranch(routes: [
        GoRoute(path: '/app/transactions', builder: (_, _) => const _TransactionsScreen()),
      ]),
      StatefulShellBranch(routes: [
        GoRoute(path: '/app/cards', builder: (_, _) => const _CardsScreen()),
      ]),
      StatefulShellBranch(routes: [
        GoRoute(path: '/app/profile', builder: (_, _) => const _ProfileScreen()),
      ]),
    ],
  ),
  GoRoute(path: '/app/chat/:chatId', builder: (_, _) => const _ChatDetailScreen()),
  GoRoute(path: '/app/cards/:id', builder: (_, _) => const _CardDetailScreen()),
  GoRoute(path: '/app/transactions/:id', builder: (_, _) => const _TransactionDetailScreen()),
  GoRoute(path: '/app/notifications', builder: (_, _) => const _NotificationsScreen()),
  GoRoute(path: '/app/settings', builder: (_, _) => const _SettingsScreen()),
];

// ---------------------------------------------------------------------------
// Placeholder screens — will be replaced with real feature screens later.
// ---------------------------------------------------------------------------

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();
  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: LoadingView()));
}

class _LoginScreen extends StatelessWidget {
  const _LoginScreen();
  @override
  Widget build(BuildContext context) =>
      const _Placeholder(title: 'Login');
}

class _RegisterScreen extends StatelessWidget {
  const _RegisterScreen();
  @override
  Widget build(BuildContext context) =>
      const _Placeholder(title: 'Register');
}

class _VerifyEmailScreen extends StatelessWidget {
  const _VerifyEmailScreen();
  @override
  Widget build(BuildContext context) =>
      const _Placeholder(title: 'Verify Email');
}

class _ForgotPasswordScreen extends StatelessWidget {
  const _ForgotPasswordScreen();
  @override
  Widget build(BuildContext context) =>
      const _Placeholder(title: 'Forgot Password');
}

class _ResetPasswordScreen extends StatelessWidget {
  const _ResetPasswordScreen();
  @override
  Widget build(BuildContext context) =>
      const _Placeholder(title: 'Reset Password');
}

class _OnboardingScreen extends StatelessWidget {
  const _OnboardingScreen();
  @override
  Widget build(BuildContext context) =>
      const _Placeholder(title: 'Onboarding');
}

class _HomeScreen extends StatelessWidget {
  const _HomeScreen();
  @override
  Widget build(BuildContext context) =>
      const _Placeholder(title: 'Home');
}

class _WalletScreen extends StatelessWidget {
  const _WalletScreen();
  @override
  Widget build(BuildContext context) =>
      const _Placeholder(title: 'Wallet');
}

class _TransactionsScreen extends StatelessWidget {
  const _TransactionsScreen();
  @override
  Widget build(BuildContext context) =>
      const _Placeholder(title: 'Transactions');
}

class _CardsScreen extends StatelessWidget {
  const _CardsScreen();
  @override
  Widget build(BuildContext context) =>
      const _Placeholder(title: 'Cards');
}

class _ProfileScreen extends StatelessWidget {
  const _ProfileScreen();
  @override
  Widget build(BuildContext context) =>
      const _Placeholder(title: 'Profile');
}

class _ChatDetailScreen extends StatelessWidget {
  const _ChatDetailScreen();
  @override
  Widget build(BuildContext context) =>
      const _Placeholder(title: 'Chat Detail');
}

class _CardDetailScreen extends StatelessWidget {
  const _CardDetailScreen();
  @override
  Widget build(BuildContext context) =>
      const _Placeholder(title: 'Card Detail');
}

class _TransactionDetailScreen extends StatelessWidget {
  const _TransactionDetailScreen();
  @override
  Widget build(BuildContext context) =>
      const _Placeholder(title: 'Transaction Detail');
}

class _NotificationsScreen extends StatelessWidget {
  const _NotificationsScreen();
  @override
  Widget build(BuildContext context) =>
      const _Placeholder(title: 'Notifications');
}

class _SettingsScreen extends StatelessWidget {
  const _SettingsScreen();
  @override
  Widget build(BuildContext context) =>
      const _Placeholder(title: 'Settings');
}

class _ErrorScreen extends StatelessWidget {
  const _ErrorScreen({required this.route});
  final String route;
  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(child: Text('Page not found: $route')),
      );
}

class _AppShell extends StatelessWidget {
  const _AppShell({required this.navigationShell});
  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: navigationShell,
        bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: navigationShell.goBranch,
        destinations: const <NavigationDestination>[
          NavigationDestination(icon: Icon(Icons.home_rounded), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.account_balance_wallet_rounded), label: 'Wallet'),
          NavigationDestination(icon: Icon(Icons.receipt_long_rounded), label: 'Transactions'),
          NavigationDestination(icon: Icon(Icons.credit_card_rounded), label: 'Cards'),
          NavigationDestination(icon: Icon(Icons.person_rounded), label: 'Profile'),
        ],
      ),
    );
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.title});
  final String title;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: Center(
          child: Text(title, style: Theme.of(context).textTheme.headlineMedium),
        ),
      );
}
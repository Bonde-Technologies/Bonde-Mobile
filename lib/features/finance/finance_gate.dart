import 'package:flutter/material.dart';
import '../../core/di/di.dart';
import '../../core/network/api_client.dart';
import 'finance_repository.dart';
import 'finance_screen.dart';

/// Live builds use the server's finance capabilities. Development builds retain
/// the existing sample flows; the backend rejects legacy writes in live mode.
class FinanceGate extends StatelessWidget {
  const FinanceGate({
    super.key,
    required this.child,
    this.section = 0,
    this.showBack = false,
  });
  final Widget child;
  final int section;
  final bool showBack;
  @override
  Widget build(BuildContext context) {
    if (!const bool.fromEnvironment('BONDE_LIVE_FINANCE')) return child;
    return FinanceScreen(
      repository: FinanceRepository(getIt<ApiClient>()),
      initialSection: section,
      showBack: showBack,
    );
  }
}

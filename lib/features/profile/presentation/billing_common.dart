import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/utils/date_helpers.dart';
import '../../../core/utils/money_formatter.dart';
import '../data/profile_repository.dart';
import 'profile_actions.dart';
import 'profile_widgets.dart' show ProfileNotice;

String creditCount(dynamic value) => NumberFormat.decimalPattern().format(
  value is num ? value : int.tryParse('$value') ?? 0,
);

String billingMoney(dynamic amount) => MoneyFormatter.format('$amount');

String welcomeCreditsDescription(Map<String, dynamic> profile) {
  final catalog = profile['catalog'] as Map?;
  final free = catalog?['free'] as Map?;
  final billing = profile['billing'] as Map?;
  final allowance =
      free?['welcomeCredits'] ??
      profile['welcomeAllowance'] ??
      billing?['welcomeAllowance'];
  return allowance == null
      ? 'One-time welcome credits for new accounts'
      : '${creditCount(allowance)} one-time welcome credits for new accounts';
}

String billingDate(dynamic value) {
  final date = DateTime.tryParse('$value');
  return date == null ? '—' : DateHelpers.short(date);
}

Future<Map<String, dynamic>> loadBilling(ProfileRepository repository) async {
  final results = await Future.wait([
    repository.get('/billing/summary'),
    repository.get('/billing/catalog'),
  ]);
  return {...results[0], 'catalog': results[1]};
}

/// Refresh the owning page only after the protected child handoff returns.
Future<void> billingOpen(
  BuildContext context,
  String path,
  Future<void> Function() refresh,
) async {
  await profilePush<void>(context, path);
  if (context.mounted) await refresh();
}

/// Persistent status uses the owning Profile pattern and remains discoverable
/// after a bottom-of-page action or a screen-reader announcement.
class BillingFeedback extends StatefulWidget {
  const BillingFeedback(this.message, {super.key});
  final String message;
  @override
  State<BillingFeedback> createState() => _BillingFeedbackState();
}

class _BillingFeedbackState extends State<BillingFeedback> {
  void reveal() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        unawaited(
          Scrollable.ensureVisible(
            context,
            duration: const Duration(milliseconds: 200),
          ),
        );
      }
    });
  }

  @override
  void initState() {
    super.initState();
    reveal();
  }

  @override
  void didUpdateWidget(covariant BillingFeedback oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.message != widget.message) reveal();
  }

  @override
  Widget build(BuildContext context) =>
      Semantics(liveRegion: true, child: ProfileNotice(widget.message));
}

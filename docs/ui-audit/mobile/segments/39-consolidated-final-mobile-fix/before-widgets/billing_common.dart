import 'package:intl/intl.dart';
import 'package:bonde/core/utils/date_helpers.dart';
import 'package:bonde/core/utils/money_formatter.dart';
import 'package:bonde/features/profile/data/profile_repository.dart';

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

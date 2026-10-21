import 'package:intl/intl.dart';

import '../../../core/utils/date_helpers.dart';
import '../../../core/utils/money_formatter.dart';
import '../data/profile_repository.dart';

String creditCount(dynamic value) => NumberFormat.decimalPattern().format(
  value is num ? value : int.tryParse('$value') ?? 0,
);

String billingMoney(dynamic amount) => MoneyFormatter.format('$amount');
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

import '../../../../core/utils/money_formatter.dart';
import '../../data/home_models.dart';

/// A ratio requires the wallet budget and wallet spending from the same UTC
/// period. Never divide all-card spend by only active budgeted-card caps.
String homeInsightBody(CardSpend? spend, {DateTime? now}) {
  if (spend == null) {
    return 'Spending information is unavailable. Pull to refresh.';
  }
  final instant = (now ?? DateTime.now()).toUtc();
  final start = spend.periodStart?.toUtc();
  final reset = spend.resetAt?.toUtc();
  final currentPeriod =
      start != null &&
      reset != null &&
      !instant.isBefore(start) &&
      instant.isBefore(reset);
  BigInt? minor(String? amount) {
    if (amount == null || !RegExp(r'^\d+(?:\.\d{1,2})?$').hasMatch(amount)) {
      return null;
    }
    final parts = amount.split('.');
    return BigInt.parse(parts.first) * BigInt.from(100) +
        BigInt.parse((parts.length == 1 ? '' : parts.last).padRight(2, '0'));
  }

  if (start != null && reset != null && !currentPeriod) {
    return 'Spending information is out of date. Pull to refresh.';
  }
  final budget = minor(spend.monthlyBudget);
  final used = minor(spend.monthlySpent);
  if (currentPeriod && budget != null && budget > BigInt.zero && used != null) {
    final percent = (used * BigInt.from(100) + budget ~/ BigInt.two) ~/ budget;
    final days =
        (reset.difference(instant).inMilliseconds / Duration.millisecondsPerDay)
            .ceil();
    return "You've used $percent% of your monthly wallet budget, with $days ${days == 1 ? 'day' : 'days'} left.";
  }
  final purchases =
      'Card purchases this month: ${MoneyFormatter.format(spend.spent)}.';
  if (!spend.hasLimit) {
    return '$purchases Set a card budget to manage monthly spending.';
  }
  return '$purchases Active monthly card budgets: ${MoneyFormatter.format(spend.limit)}.';
}

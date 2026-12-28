import 'package:bonde/features/cards/data/card_models.dart';
import 'package:bonde/features/home/data/home_models.dart';

enum SpendingCategory {
  groceries('GROCERIES', 'Groceries', 'groceries'),
  entertainment('ENTERTAINMENT', 'Entertainment', 'entertainment'),
  travel('TRAVEL', 'Travel', 'travel'),
  dining('DINING', 'Dining', 'dining'),
  shopping('SHOPPING', 'Shopping', 'shopping'),
  electricity('ELECTRICITY', 'Electricity', 'electricity');

  const SpendingCategory(this.code, this.label, this.icon);
  final String code;
  final String label;
  final String icon;
  String get asset => 'assets/icons/agent_card/$icon.png';
  static SpendingCategory? fromCode(Object? code) {
    for (final category in values) {
      if (category.code == code) return category;
    }
    return null;
  }
}

int moneyMinor(String amount) {
  final parts = amount.split('.');
  return int.parse(parts.first) * 100 +
      int.parse((parts.length > 1 ? parts.last : '').padRight(2, '0'));
}

String moneyDecimal(int minor) =>
    '${minor ~/ 100}.${(minor % 100).toString().padLeft(2, '0')}';

class WalletActivity {
  const WalletActivity(this.transaction, this.category);
  factory WalletActivity.fromJson(Map<String, dynamic> json) => WalletActivity(
    HomeTransaction.fromJson(json),
    SpendingCategory.fromCode(
      (json['metadata'] as Map<String, dynamic>?)?['walletCategory'],
    ),
  );
  final HomeTransaction transaction;
  final SpendingCategory? category;
  bool get isSpend =>
      transaction.isSettled &&
      (transaction.type == HomeTransactionType.payment ||
          transaction.type == HomeTransactionType.withdrawal);
}

enum AnalyticsPeriod { week, month, year }

class AnalyticsWindow {
  const AnalyticsWindow(this.start, this.end, this.previousStart);
  factory AnalyticsWindow.forPeriod(AnalyticsPeriod period, DateTime now) {
    final start = switch (period) {
      AnalyticsPeriod.week => DateTime(
        now.year,
        now.month,
        now.day - now.weekday + 1,
      ),
      AnalyticsPeriod.month => DateTime(now.year, now.month),
      AnalyticsPeriod.year => DateTime(now.year),
    };
    return AnalyticsWindow(
      start,
      switch (period) {
        AnalyticsPeriod.week => DateTime(
          start.year,
          start.month,
          start.day + 7,
        ),
        AnalyticsPeriod.month => DateTime(start.year, start.month + 1),
        AnalyticsPeriod.year => DateTime(start.year + 1),
      },
      switch (period) {
        AnalyticsPeriod.week => DateTime(
          start.year,
          start.month,
          start.day - 7,
        ),
        AnalyticsPeriod.month => DateTime(start.year, start.month - 1),
        AnalyticsPeriod.year => DateTime(start.year - 1),
      },
    );
  }
  final DateTime start;
  final DateTime end;
  final DateTime previousStart;
  bool contains(DateTime time) => !time.isBefore(start) && time.isBefore(end);
  int spend(
    Iterable<WalletActivity> rows,
    String currency, {
    bool previous = false,
  }) => rows
      .where(
        (row) =>
            row.isSpend &&
            row.transaction.currency == currency &&
            (previous
                ? !row.transaction.createdAt.toLocal().isBefore(
                        previousStart,
                      ) &&
                      row.transaction.createdAt.toLocal().isBefore(start)
                : contains(row.transaction.createdAt.toLocal())),
      )
      .fold(0, (sum, row) => sum + moneyMinor(row.transaction.amount));
}

class WalletAllocation {
  WalletAllocation.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = json['cardName'] as String,
      last4 = json['last4'] as String,
      limit = json['monthlyLimit'] as String,
      spent = json['spent'] as String,
      lockTypes = List<String>.from(json['lockTypes'] as List<dynamic>);
  final String id;
  final String name;
  final String last4;
  final String limit;
  final String spent;
  final List<String> lockTypes;
  CardVariant get variant {
    if (lockTypes.contains('SELF_DESTRUCT')) return CardVariant.selfDestruct;
    if (lockTypes.contains('MERCHANT')) return CardVariant.merchantLocked;
    if (lockTypes.contains('TIME')) return CardVariant.timeLocked;
    if (lockTypes.contains('CATEGORY')) return CardVariant.categoryLocked;
    if (lockTypes.contains('BUDGET')) return CardVariant.budgetLocked;
    return CardVariant.standard;
  }

  double get progress => moneyMinor(limit) > 0
      ? (moneyMinor(spent) / moneyMinor(limit)).clamp(0, 1)
      : 0;
  int get percent => moneyMinor(limit) > 0
      ? (moneyMinor(spent) * 100 / moneyMinor(limit)).round()
      : 0;
  String get remaining => moneyDecimal(
    (moneyMinor(limit) - moneyMinor(spent)).clamp(0, moneyMinor(limit)),
  );
}

class WalletBudget {
  WalletBudget.fromJson(Map<String, dynamic> json)
    : currency = json['currency'] as String,
      limit = json['monthlyBudget'] as String?,
      spent = json['spent'] as String,
      resetAt = DateTime.parse(json['resetAt'] as String),
      daysRemaining = json['daysRemaining'] as int,
      allocations = (json['allocations'] as List<dynamic>)
          .map((row) => WalletAllocation.fromJson(row as Map<String, dynamic>))
          .toList();
  final String currency;
  final String? limit;
  final String spent;
  final DateTime resetAt;
  final int daysRemaining;
  final List<WalletAllocation> allocations;
  int get percent => limit != null && moneyMinor(limit!) > 0
      ? (moneyMinor(spent) * 100 / moneyMinor(limit!)).round()
      : 0;
  double get progress => limit != null && moneyMinor(limit!) > 0
      ? (moneyMinor(spent) / moneyMinor(limit!)).clamp(0, 1)
      : 0;
}

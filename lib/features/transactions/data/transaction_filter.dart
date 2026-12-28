import '../../../core/utils/date_helpers.dart';
import 'transaction_record.dart';

enum TransactionDirection { inflow, outflow }

enum TransactionFilterStatus {
  all('All status'),
  completed('Completed'),
  pending('Pending'),
  failed('Failed');

  const TransactionFilterStatus(this.label);
  final String label;
}

enum TransactionCategory {
  all('All', {}),
  transport('Transport', {'TRANSPORT', 'TRAVEL'}),
  utilities('Bill & utilities', {
    'ELECTRICITY',
    'UTILITIES',
    'BILLS',
    'BILL_UTILITIES',
  }),
  dining('Dining', {'DINING', 'DINNING'}),
  health('Health', {'HEALTH'}),
  shopping('Shopping', {'SHOPPING'}),
  groceries('Groceries', {'GROCERIES'});

  const TransactionCategory(this.label, this.codes);
  final String label;
  final Set<String> codes;
}

/// Filters owned history using the same effective status and direction as rows.
/// Date boundaries are inclusive calendar days in the profile display timezone.
class TransactionFilter {
  const TransactionFilter({
    this.startDate,
    this.endDate,
    this.direction,
    this.status = TransactionFilterStatus.all,
    this.category = TransactionCategory.all,
  });

  final DateTime? startDate, endDate;
  final TransactionDirection? direction;
  final TransactionFilterStatus status;
  final TransactionCategory category;

  bool get isDefault =>
      startDate == null &&
      endDate == null &&
      direction == null &&
      status == TransactionFilterStatus.all &&
      category == TransactionCategory.all;

  static DateTime calendarDay(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  bool matches(TransactionRecord item) {
    final day = calendarDay(DateHelpers.display(item.createdAt));
    if (startDate != null && day.isBefore(calendarDay(startDate!))) {
      return false;
    }
    if (endDate != null && day.isAfter(calendarDay(endDate!))) return false;
    if (direction != null &&
        item.isCredit != (direction == TransactionDirection.inflow)) {
      return false;
    }
    if (!switch (status) {
      TransactionFilterStatus.all => true,
      TransactionFilterStatus.completed => item.statusLabel == 'Successful',
      TransactionFilterStatus.pending => item.statusLabel == 'Pending',
      TransactionFilterStatus.failed =>
        item.statusLabel == 'Failed' || item.statusLabel == 'Declined',
    }) {
      return false;
    }
    if (category != TransactionCategory.all) {
      final code = (item.field('walletCategory') ?? item.field('category'))
          ?.toUpperCase()
          .replaceAll(RegExp(r'[\s&-]+'), '_');
      if (!category.codes.contains(code)) return false;
    }
    return true;
  }
}

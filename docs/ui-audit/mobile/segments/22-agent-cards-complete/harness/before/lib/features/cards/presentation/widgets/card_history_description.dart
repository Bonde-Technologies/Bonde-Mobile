import 'package:intl/intl.dart';

import 'package:bonde/core/utils/money_formatter.dart';
import '../../data/card_models.dart';

String cardHistoryDescription(
  CardHistoryDto entry,
  List<CardHistoryDto> history,
) {
  final reason = entry.changes['reason'];
  if (entry.event == 'pause') {
    return reason is String && reason.trim().isNotEmpty
        ? reason
        : 'Paused by primary owner';
  }
  if (entry.event == 'resume') return 'By primary owner';
  if (entry.event == 'create') {
    final ordered = [...history]
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final names = <String>[];
    final types = <String>[];
    for (final item in ordered.where(
      (item) =>
          !item.createdAt.isBefore(entry.createdAt) && item.id != entry.id,
    )) {
      if (![
        'lock.create',
        'merchant.add',
        'category.create',
      ].contains(item.event)) {
        break;
      }
      final merchant = item.changes['merchant'];
      if (merchant is Map && merchant['merchantName'] is String) {
        names.add(merchant['merchantName'] as String);
      }
      final lock = item.changes['lock'];
      if (lock is Map && lock['lockType'] is String) {
        types.add(lock['lockType'] as String);
      }
    }
    if (names.isNotEmpty) {
      return 'Initial setup — locked to ${names.join(', ')}';
    }
    final rule = switch (types.firstOrNull) {
      'SELF_DESTRUCT' => 'Self-Destruct card',
      'MERCHANT' => 'merchant restrictions',
      'TIME' => 'active period set',
      'CATEGORY' => 'category restrictions',
      'BUDGET' => 'budget set',
      _ => 'card configured',
    };
    return 'Initial setup — $rule';
  }

  final before = entry.changes['before'];
  final after = entry.changes['after'];
  if (before is Map && after is Map) {
    final descriptions = <String>[];
    for (final field in const {
      'maxSpendLimit': 'Spending ceiling',
      'monthlyLimit': 'Monthly budget',
    }.entries) {
      if (!after.containsKey(field.key)) continue;
      final oldAmount = double.tryParse('${before[field.key]}');
      final newAmount = double.tryParse('${after[field.key]}');
      if (newAmount == null || oldAmount == newAmount) continue;
      final currency = '${entry.changes['currency'] ?? 'NGN'}';
      final prefix = switch (currency.toUpperCase()) {
        'USD' => r'$',
        'EUR' => '€',
        'GBP' => '£',
        _ => MoneyFormatter.prefixFor(currency),
      };
      String amount(double value) =>
          '$prefix${NumberFormat('#,##0.##').format(value)}';
      descriptions.add(
        oldAmount == null
            ? '${field.value} set to ${amount(newAmount)}'
            : '${field.value} ${newAmount > oldAmount ? 'raised' : 'lowered'} ${amount(oldAmount)} → ${amount(newAmount)}',
      );
    }
    if (before['nickname'] != after['nickname'] &&
        after.containsKey('nickname')) {
      descriptions.add('Card name changed to ${after['nickname']}');
    }
    if (after['merchants'] is List &&
        '${before['merchants']}' != '${after['merchants']}') {
      descriptions.add(
        'Allowed merchants: ${(after['merchants'] as List).join(', ')}',
      );
    }
    if (after['categories'] is List &&
        '${before['categories']}' != '${after['categories']}') {
      descriptions.add('Allowed categories updated');
    }
    final lockBefore = before['lock'];
    final lockAfter = after['lock'];
    if (lockBefore is Map &&
        lockAfter is Map &&
        '${lockBefore['config']}' != '${lockAfter['config']}') {
      descriptions.add('Card rules updated');
    }
    if (descriptions.isNotEmpty) return descriptions.join('\n');
  }
  final merchant = entry.changes['merchant'];
  if (merchant is Map && merchant['merchantName'] is String) {
    return merchant['merchantName'] as String;
  }
  return switch (entry.event) {
    'cancel' => 'Permanently disabled by primary owner',
    'limit' ||
    'update' ||
    'rules.update' ||
    'lock.update' => 'Rules updated by primary owner',
    'lock.create' => 'Card restrictions configured',
    'lock.delete' => 'Card restriction removed',
    'category.create' ||
    'category.update' ||
    'category.delete' => 'Allowed categories updated',
    _ => 'Card activity recorded',
  };
}

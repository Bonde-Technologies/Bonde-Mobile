import 'package:intl/intl.dart';

/// Formats a money amount from a two-decimal-string into a displayable
/// currency string, e.g. `"₦1,250.00"`.
///
/// Backend transmits money as strings to avoid floating-point rounding
/// errors. This formatter uses [NumberFormat] to produce a locale-aware
/// string; the prefix/symbol should be resolved from the wallet's currency
/// code at the UI layer and passed via the prefix argument.
class MoneyFormatter {
  const MoneyFormatter._();

  static final _decimalFormat = NumberFormat('#,##0.00');
  static final _compactFormat = NumberFormat.compactCurrency(decimalDigits: 2);

  /// `₦1,250.00`
  static String format(String amount, {String prefix = '₦'}) {
    final parsed = double.tryParse(amount);
    if (parsed == null) return '$prefix$amount';
    return '$prefix${_decimalFormat.format(parsed)}';
  }

  /// `₦1.2M`
  static String compact(String amount, {String prefix = '₦'}) {
    final parsed = double.tryParse(amount);
    if (parsed == null) return '$prefix$amount';
    final value = _compactFormat.format(parsed);
    return '$prefix${value.replaceAll(RegExp(r'[^\d.,KMB]'), '')}';
  }

  /// Currency symbol for [currency] (₦ for NGN) so the raw code is only used
  /// as a fallback for an unknown currency.
  static String prefixFor(String currency) =>
      currency.toUpperCase() == 'NGN' ? '₦' : '$currency ';
}

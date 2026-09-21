import 'package:intl/intl.dart';

/// Date-time display utilities.
class DateHelpers {
  const DateHelpers._();

  static final _short = DateFormat('dd MMM yyyy');
  static final _time = DateFormat('hh:mm a');
  static final _full = DateFormat('dd MMM yyyy, hh:mm a');
  static final _relativeShort = DateFormat('MMM d');

  /// `12 Sep 2026`
  static String short(DateTime dt) => _short.format(dt);

  /// `02:30 PM`
  static String time(DateTime dt) => _time.format(dt);

  /// `12 Sep 2026, 02:30 PM`
  static String full(DateTime dt) => _full.format(dt);

  /// `Sep 12`
  static String monthDay(DateTime dt) => _relativeShort.format(dt);

  /// A human-friendly relative timestamp (today, yesterday, or date).
  static String relative(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dt.year, dt.month, dt.day);
    final diff = today.difference(target).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    if (diff < 7) return '$diff days ago';
    return short(dt);
  }
}

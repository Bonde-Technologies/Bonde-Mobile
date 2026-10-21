import 'package:intl/intl.dart';
import '../services/profile_preferences.dart';

/// Date-time display utilities.
class DateHelpers {
  const DateHelpers._();

  static DateFormat get _short => DateFormat(
    ProfilePreferences.instance.value['dateFormat'] as String? ?? 'dd MMM yyyy',
  );
  static final _time = DateFormat('hh:mm a');
  static DateFormat get _full => DateFormat(
    '${ProfilePreferences.instance.value['dateFormat'] ?? 'dd MMM yyyy'}, hh:mm a',
  );
  static DateTime display(DateTime dt) =>
      switch (ProfilePreferences.instance.value['timeZone']) {
        'UTC' => dt.toUtc(),
        'Africa/Lagos' => dt.toUtc().add(const Duration(hours: 1)),
        _ => dt.toLocal(),
      };
  static final _relativeShort = DateFormat('MMM d');

  /// `12 Sep 2026`
  static String short(DateTime dt) => _short.format(display(dt));

  /// `02:30 PM`
  static String time(DateTime dt) => _time.format(display(dt));

  /// `12 Sep 2026, 02:30 PM`
  static String full(DateTime dt) => _full.format(display(dt));

  /// `Sep 12`
  static String monthDay(DateTime dt) => _relativeShort.format(display(dt));

  /// A terse relative timestamp for feed rows (`Just now`, `10m ago`,
  /// `3h ago`, `Yesterday`, then `Sep 12`).
  static String timeAgo(DateTime dt) {
    final now = display(DateTime.now());
    final local = display(dt);
    final diff = now.difference(local);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(local.year, local.month, local.day);
    final days = today.difference(target).inDays;
    if (days == 0) return 'Just now';
    if (days == 1) return 'Yesterday';
    return monthDay(dt);
  }

  /// A human-friendly relative timestamp (today, yesterday, or date).
  static String relative(DateTime dt) {
    final now = display(DateTime.now());
    final local = display(dt);
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(local.year, local.month, local.day);
    final diff = today.difference(target).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    if (diff < 7) return '$diff days ago';
    return short(dt);
  }
}

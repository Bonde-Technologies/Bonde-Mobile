import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../utils/responsive.dart';

/// Which calendar grid is currently shown.
enum _PickerView { days, months, years }

/// Reusable Bonde calendar picker dialog.
///
/// Opens via `showDialog` and pops the picked `DateTime` via the Save button
/// (or `null` via Cancel). Purely visual; the caller owns triggering it — this
/// component only renders the calendar itself.
class BondeCalendarPickerDialog extends StatefulWidget {
  const BondeCalendarPickerDialog({
    super.key,
    required this.initialDate,
    this.eventDates,
  });

  /// The date selected when the dialog opens.
  final DateTime initialDate;

  /// Dates (day precision) marked with a dot on the calendar.
  final Set<DateTime>? eventDates;

  @override
  State<BondeCalendarPickerDialog> createState() =>
      _BondeCalendarPickerDialogState();
}

class _BondeCalendarPickerDialogState extends State<BondeCalendarPickerDialog> {
  late DateTime _displayedMonth;
  late DateTime _selectedDate;
  _PickerView _currentView = _PickerView.days;

  static const List<String> _weekdays = [
    'Mo',
    'Tu',
    'We',
    'Th',
    'Fr',
    'Sa',
    'Su',
  ];
  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  static const List<String> _fullMonths = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.initialDate;
    _displayedMonth = DateTime(
      widget.initialDate.year,
      widget.initialDate.month,
    );
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  void _previous() {
    setState(() {
      if (_currentView == _PickerView.days) {
        _displayedMonth = DateTime(
          _displayedMonth.year,
          _displayedMonth.month - 1,
        );
      } else if (_currentView == _PickerView.years) {
        _displayedMonth = DateTime(
          _displayedMonth.year - 12,
          _displayedMonth.month,
        );
      }
    });
  }

  void _next() {
    setState(() {
      if (_currentView == _PickerView.days) {
        _displayedMonth = DateTime(
          _displayedMonth.year,
          _displayedMonth.month + 1,
        );
      } else if (_currentView == _PickerView.years) {
        _displayedMonth = DateTime(
          _displayedMonth.year + 12,
          _displayedMonth.month,
        );
      }
    });
  }

  String get _headerLabel {
    if (_currentView == _PickerView.years) {
      return '${_displayedMonth.year - 5} - ${_displayedMonth.year + 6}';
    }
    return '${_fullMonths[_displayedMonth.month - 1]} ${_displayedMonth.year}';
  }

  void _toggleMonthView() {
    setState(() {
      _currentView = _currentView == _PickerView.days
          ? _PickerView.months
          : _PickerView.days;
    });
  }

  List<DateTime> _generateCalendarDays() {
    final firstDayOfMonth = DateTime(
      _displayedMonth.year,
      _displayedMonth.month,
    );
    final leadingDays = firstDayOfMonth.weekday - 1;
    final startDate = firstDayOfMonth.subtract(Duration(days: leadingDays));
    return List.generate(42, (index) => startDate.add(Duration(days: index)));
  }

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: Colors.transparent,
    insetPadding: const EdgeInsets.symmetric(horizontal: 20),
    child: Container(
      width: context.dsW(340),
      padding: EdgeInsets.all(context.dsW(20)),
      decoration: BoxDecoration(
        color: Brand.calendarSurface,
        borderRadius: BorderRadius.circular(context.dsR(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildHeader(),
          SizedBox(height: context.dsH(16)),
          switch (_currentView) {
            _PickerView.days => _buildDaysGrid(),
            _PickerView.months => _buildMonthsGrid(),
            _PickerView.years => _buildYearsGrid(),
          },
          SizedBox(height: context.dsH(20)),
          _buildFooter(),
        ],
      ),
    ),
  );

  Widget _buildHeader() => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      IconButton(
        icon: const Icon(Icons.chevron_left, color: Colors.white70),
        onPressed: _currentView == _PickerView.months ? null : _previous,
        splashRadius: context.dsR(20),
      ),
      Expanded(
        child: GestureDetector(
          onTap: _toggleMonthView,
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    _headerLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: context.dsSp(18),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                SizedBox(width: context.dsW(4)),
                Icon(
                  _currentView == _PickerView.days
                      ? Icons.arrow_drop_down
                      : Icons.arrow_drop_up,
                  color: Brand.primary,
                ),
              ],
            ),
          ),
        ),
      ),
      IconButton(
        icon: const Icon(Icons.chevron_right, color: Colors.white70),
        onPressed: _currentView == _PickerView.months ? null : _next,
        splashRadius: context.dsR(20),
      ),
    ],
  );

  Widget _buildFooter() => Row(
    children: [
      Expanded(
        child: SizedBox(
          height: context.dsH(48),
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Brand.calendarCellMuted,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(context.dsR(12)),
              ),
            ),
            onPressed: () => Navigator.pop(context, null),
            child: Text(
              'Cancel',
              style: TextStyle(
                color: Colors.white70,
                fontSize: context.dsSp(16),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
      SizedBox(width: context.dsW(12)),
      Expanded(
        child: SizedBox(
          height: context.dsH(48),
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Brand.primary,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(context.dsR(12)),
              ),
            ),
            onPressed: () => Navigator.pop(context, _selectedDate),
            child: Text(
              'Save',
              style: TextStyle(
                color: Colors.white,
                fontSize: context.dsSp(16),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    ],
  );

  Widget _buildDaysGrid() {
    final days = _generateCalendarDays();
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 49,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        mainAxisSpacing: context.dsH(8),
        crossAxisSpacing: context.dsW(8),
      ),
      itemBuilder: (context, index) {
        if (index < 7) {
          return Container(
            decoration: BoxDecoration(
              color: Brand.calendarCellMuted,
              borderRadius: BorderRadius.circular(context.dsR(10)),
            ),
            alignment: Alignment.center,
            child: Text(
              _weekdays[index],
              style: TextStyle(
                color: Colors.white,
                fontSize: context.dsSp(14),
                fontWeight: FontWeight.w600,
              ),
            ),
          );
        }

        final date = days[index - 7];
        final isCurrentMonth = date.month == _displayedMonth.month;
        final isSelected = _isSameDay(date, _selectedDate);
        final isStartOfCurrentMonth = date.day == 1 && isCurrentMonth;
        final hasEvent =
            widget.eventDates?.any((d) => _isSameDay(d, date)) ?? false;

        Color textColor;
        final Color fill;
        final Color? borderColor;

        if (isSelected) {
          fill = Brand.calendarSelected;
          borderColor = Brand.primary;
          textColor = Colors.white;
        } else if (isStartOfCurrentMonth) {
          fill = Brand.primary;
          borderColor = null;
          textColor = Colors.white;
        } else {
          fill = Brand.calendarCell;
          borderColor = null;
          textColor = isCurrentMonth ? Colors.white : Colors.white38;
        }

        return InkWell(
          onTap: () => setState(() => _selectedDate = date),
          borderRadius: BorderRadius.circular(context.dsR(10)),
          child: Container(
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(context.dsR(10)),
              border: borderColor == null
                  ? null
                  : Border.all(color: borderColor, width: 2),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Text(
                  '${date.day}',
                  style: TextStyle(
                    color: textColor,
                    fontSize: context.dsSp(15),
                    fontWeight: isSelected || isStartOfCurrentMonth
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                ),
                if (hasEvent)
                  Positioned(
                    bottom: context.dsH(4),
                    child: Container(
                      width: context.dsR(4),
                      height: context.dsR(4),
                      decoration: const BoxDecoration(
                        color: Brand.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  BoxDecoration _gridCellDecoration(bool isCurrent) => BoxDecoration(
    color: isCurrent ? Brand.primary : Brand.calendarCell,
    borderRadius: BorderRadius.circular(context.dsR(10)),
  );

  Widget _buildMonthsGrid() => Column(
    children: [
      GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 12,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: context.dsW(10),
          crossAxisSpacing: context.dsW(10),
          childAspectRatio: 2.2,
        ),
        itemBuilder: (context, index) {
          final isCurrent = index + 1 == _displayedMonth.month;
          return InkWell(
            onTap: () {
              setState(() {
                _displayedMonth = DateTime(_displayedMonth.year, index + 1);
                _currentView = _PickerView.days;
              });
            },
            borderRadius: BorderRadius.circular(context.dsR(10)),
            child: Container(
              decoration: _gridCellDecoration(isCurrent),
              alignment: Alignment.center,
              child: Text(
                _months[index],
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ),
          );
        },
      ),
      SizedBox(height: context.dsH(12)),
      TextButton(
        onPressed: () => setState(() => _currentView = _PickerView.years),
        child: Text(
          'Select Year',
          style: TextStyle(color: Brand.primary, fontSize: context.dsSp(15)),
        ),
      ),
    ],
  );

  Widget _buildYearsGrid() {
    final startYear = _displayedMonth.year - 5;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 12,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: context.dsW(10),
        crossAxisSpacing: context.dsW(10),
        childAspectRatio: 2.2,
      ),
      itemBuilder: (context, index) {
        final year = startYear + index;
        final isCurrent = year == _displayedMonth.year;
        return InkWell(
          onTap: () {
            setState(() {
              _displayedMonth = DateTime(year, _displayedMonth.month);
              _currentView = _PickerView.months;
            });
          },
          borderRadius: BorderRadius.circular(context.dsR(10)),
          child: Container(
            decoration: _gridCellDecoration(isCurrent),
            alignment: Alignment.center,
            child: Text(
              '$year',
              style: TextStyle(
                color: Colors.white,
                fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        );
      },
    );
  }
}

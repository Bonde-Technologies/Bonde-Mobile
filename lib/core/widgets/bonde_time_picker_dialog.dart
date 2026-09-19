import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../utils/responsive.dart';

/// Result of a `showDialog` on [BondeTimePickerDialog]'s Save button.
class BondeTimePickerResult {
  const BondeTimePickerResult({
    required this.hour,
    required this.minute,
    required this.second,
    required this.isAm,
  });

  /// Hour in 1-12 (period) form.
  final int hour;
  final int minute;
  final int second;

  /// True when the selection is in the morning half of the day.
  final bool isAm;

  /// Converts to a 24-hour [TimeOfDay].
  TimeOfDay toTimeOfDay() {
    var h = hour;
    if (!isAm && h < 12) h += 12;
    if (isAm && h == 12) h = 0;
    return TimeOfDay(hour: h, minute: minute);
  }

  @override
  bool operator ==(Object other) =>
      other is BondeTimePickerResult &&
      other.hour == hour &&
      other.minute == minute &&
      other.second == second &&
      other.isAm == isAm;

  @override
  int get hashCode => Object.hash(hour, minute, second, isAm);

  @override
  String toString() =>
      'BondeTimePickerResult(hour: $hour, minute: $minute, '
      'second: $second, isAm: $isAm)';
}

/// Reusable Bonde time picker dialog with hour/minute/second and AM/PM wheels.
///
/// Opens via `showDialog` and pops a [BondeTimePickerResult] on Save, or
/// `null` on Cancel. Purely the component — the trigger is owned by the caller.
class BondeTimePickerDialog extends StatefulWidget {
  const BondeTimePickerDialog({
    super.key,
    this.title = 'Set time',
    this.initialHour = 6,
    this.initialMinute = 28,
    this.initialSecond = 55,
    this.initialIsAm = false,
  });

  final String title;

  /// Initial hour in 1-12 (period) form.
  final int initialHour;
  final int initialMinute;
  final int initialSecond;
  final bool initialIsAm;

  @override
  State<BondeTimePickerDialog> createState() => _BondeTimePickerDialogState();
}

class _BondeTimePickerDialogState extends State<BondeTimePickerDialog> {
  late final FixedExtentScrollController _hourController;
  late final FixedExtentScrollController _minuteController;
  late final FixedExtentScrollController _secondController;
  late final FixedExtentScrollController _periodController;

  late int _selectedHour;
  late int _selectedMinute;
  late int _selectedSecond;
  late bool _isAm;

  @override
  void initState() {
    super.initState();
    _selectedHour = widget.initialHour;
    _selectedMinute = widget.initialMinute;
    _selectedSecond = widget.initialSecond;
    _isAm = widget.initialIsAm;

    _hourController = FixedExtentScrollController(
      initialItem: _selectedHour - 1,
    );
    _minuteController = FixedExtentScrollController(
      initialItem: _selectedMinute,
    );
    _secondController = FixedExtentScrollController(
      initialItem: _selectedSecond,
    );
    _periodController = FixedExtentScrollController(initialItem: _isAm ? 0 : 1);
  }

  @override
  void dispose() {
    _hourController.dispose();
    _minuteController.dispose();
    _secondController.dispose();
    _periodController.dispose();
    super.dispose();
  }

  String _formatNumber(int number) => number.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: Colors.transparent,
    insetPadding: const EdgeInsets.symmetric(horizontal: 20),
    child: Container(
      width: context.dsW(340),
      padding: EdgeInsets.fromLTRB(
        context.dsW(20),
        context.dsH(24),
        context.dsW(20),
        context.dsH(20),
      ),
      decoration: BoxDecoration(
        color: Brand.calendarSurface,
        borderRadius: BorderRadius.circular(context.dsR(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.title,
            style: TextStyle(
              color: Colors.white,
              fontSize: context.dsSp(18),
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: context.dsH(24)),
          SizedBox(
            height: context.dsH(180),
            child: Stack(
              alignment: Alignment.center,
              children: [_buildFrame(), _buildWheels()],
            ),
          ),
          SizedBox(height: context.dsH(24)),
          _buildFooter(),
        ],
      ),
    ),
  );

  Widget _buildFrame() {
    Widget box() => Container(
      height: context.dsH(56),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(context.dsR(16)),
        border: Border.all(color: Brand.timeFrameBorder, width: 1),
      ),
    );

    return Row(
      children: [
        Expanded(flex: 3, child: box()),
        SizedBox(width: context.dsW(8)),
        Expanded(flex: 1, child: box()),
      ],
    );
  }

  Widget _buildWheels() => Row(
    children: [
      Expanded(
        child: _buildWheel(
          controller: _hourController,
          itemCount: 12,
          selectedValue: _selectedHour - 1,
          onSelectedItemChanged: (index) {
            setState(() => _selectedHour = index + 1);
          },
          builder: (index) => _formatNumber(index + 1),
        ),
      ),
      Text(
        ':',
        style: TextStyle(
          color: Colors.white,
          fontSize: context.dsSp(22),
          fontWeight: FontWeight.bold,
        ),
      ),
      Expanded(
        child: _buildWheel(
          controller: _minuteController,
          itemCount: 60,
          selectedValue: _selectedMinute,
          onSelectedItemChanged: (index) {
            setState(() => _selectedMinute = index);
          },
          builder: (index) => _formatNumber(index),
        ),
      ),
      Text(
        ':',
        style: TextStyle(
          color: Colors.white,
          fontSize: context.dsSp(22),
          fontWeight: FontWeight.bold,
        ),
      ),
      Expanded(
        child: _buildWheel(
          controller: _secondController,
          itemCount: 60,
          selectedValue: _selectedSecond,
          onSelectedItemChanged: (index) {
            setState(() => _selectedSecond = index);
          },
          builder: (index) => _formatNumber(index),
        ),
      ),
      SizedBox(width: context.dsW(8)),
      Expanded(
        child: _buildWheel(
          controller: _periodController,
          itemCount: 2,
          selectedValue: _isAm ? 0 : 1,
          onSelectedItemChanged: (index) {
            setState(() => _isAm = index == 0);
          },
          builder: (index) => index == 0 ? 'AM' : 'PM',
        ),
      ),
    ],
  );

  Widget _buildWheel({
    required FixedExtentScrollController controller,
    required int itemCount,
    required ValueChanged<int> onSelectedItemChanged,
    required String Function(int index) builder,
    required int selectedValue,
  }) => ListWheelScrollView.useDelegate(
    controller: controller,
    itemExtent: context.dsH(52),
    perspective: 0.003,
    diameterRatio: 1.2,
    physics: const FixedExtentScrollPhysics(),
    onSelectedItemChanged: onSelectedItemChanged,
    childDelegate: ListWheelChildBuilderDelegate(
      childCount: itemCount,
      builder: (context, index) {
        final isSelected = index == selectedValue;
        return Center(
          child: Text(
            builder(index),
            style: TextStyle(
              color: isSelected
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.25),
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              fontSize: context.dsSp(22),
            ),
          ),
        );
      },
    ),
  );

  Widget _buildFooter() => Row(
    children: [
      Expanded(
        child: SizedBox(
          height: context.dsH(48),
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Brand.timeCancelFill,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(context.dsR(14)),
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
                borderRadius: BorderRadius.circular(context.dsR(14)),
              ),
            ),
            onPressed: () {
              Navigator.pop(
                context,
                BondeTimePickerResult(
                  hour: _selectedHour,
                  minute: _selectedMinute,
                  second: _selectedSecond,
                  isAm: _isAm,
                ),
              );
            },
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
}

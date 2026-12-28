import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:bonde/core/widgets/bonde_calendar_picker_dialog.dart';
import '../data/transaction_filter.dart';

Future<TransactionFilter?> showTransactionFilterSheet(
  BuildContext context,
  TransactionFilter initial,
) => showModalBottomSheet<TransactionFilter>(
  context: context,
  isScrollControlled: true,
  useRootNavigator: true,
  useSafeArea: true,
  constraints: BoxConstraints(
    maxHeight: MediaQuery.sizeOf(context).height * 0.8,
    maxWidth: BondeMetrics.maxContentWidth,
  ),
  backgroundColor: Colors.transparent,
  builder: (_) => TransactionFilterBottomSheet(initial: initial),
);

class TransactionFilterBottomSheet extends StatefulWidget {
  const TransactionFilterBottomSheet({super.key, required this.initial});
  final TransactionFilter initial;

  @override
  State<TransactionFilterBottomSheet> createState() =>
      _TransactionFilterBottomSheetState();
}

class _TransactionFilterBottomSheetState
    extends State<TransactionFilterBottomSheet> {
  late DateTime? _start = widget.initial.startDate;
  late DateTime? _end = widget.initial.endDate;
  late TransactionDirection? _direction = widget.initial.direction;
  late TransactionFilterStatus _status = widget.initial.status;
  late TransactionCategory _category = widget.initial.category;

  bool get _invalidRange =>
      _start != null &&
      _end != null &&
      TransactionFilter.calendarDay(
        _start!,
      ).isAfter(TransactionFilter.calendarDay(_end!));

  Future<void> _pickDate({required bool start}) async {
    final date = await showDialog<DateTime>(
      context: context,
      builder: (_) => BondeCalendarPickerDialog(
        initialDate:
            (start ? _start : _end) ?? _start ?? _end ?? DateTime.now(),
      ),
    );
    if (date != null && mounted) {
      setState(() {
        if (start) {
          _start = date;
        } else {
          _end = date;
        }
      });
    }
  }

  void _reset() => setState(() {
    _start = null;
    _end = null;
    _direction = null;
    _status = TransactionFilterStatus.all;
    _category = TransactionCategory.all;
  });

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFF161618),
    borderRadius: BorderRadius.vertical(top: Radius.circular(context.dsR(28))),
    clipBehavior: Clip.antiAlias,
    child: SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: context.dsW(20),
                vertical: context.dsH(16),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: SizedBox.square(
                      dimension: context.dsW(36),
                      child: IconButton(
                        tooltip: 'Close filter',
                        padding: EdgeInsets.zero,
                        style: IconButton.styleFrom(
                          backgroundColor: Brand.surfaceContainer,
                          foregroundColor: Colors.white,
                          shape: const CircleBorder(),
                        ),
                        onPressed: () => Navigator.pop(context),
                        icon: Icon(Icons.close, size: context.dsW(18)),
                      ),
                    ),
                  ),
                  SizedBox(height: context.dsH(16)),
                  Text(
                    'Filter',
                    style: TextStyle(
                      fontSize: context.dsSp(20),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: context.dsH(18)),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _DateField(
                          label: 'Start date',
                          date: _start,
                          onTap: () => _pickDate(start: true),
                        ),
                      ),
                      SizedBox(width: context.dsW(14)),
                      Expanded(
                        child: _DateField(
                          label: 'End date',
                          date: _end,
                          onTap: () => _pickDate(start: false),
                        ),
                      ),
                    ],
                  ),
                  if (_invalidRange)
                    Padding(
                      padding: EdgeInsets.only(top: context.dsH(8)),
                      child: const Text(
                        'End date must be on or after start date.',
                        style: TextStyle(color: Brand.error),
                      ),
                    ),
                  SizedBox(height: context.dsH(22)),
                  const _SectionLabel('Transaction Type'),
                  SizedBox(height: context.dsH(12)),
                  _OptionGrid(
                    children: [
                      for (final direction in TransactionDirection.values)
                        _RadioOption(
                          label: direction == TransactionDirection.inflow
                              ? 'Inflow'
                              : 'Outflow',
                          selected: _direction == direction,
                          onTap: () => setState(() => _direction = direction),
                        ),
                    ],
                  ),
                  SizedBox(height: context.dsH(22)),
                  const _SectionLabel('Transaction Status'),
                  SizedBox(height: context.dsH(12)),
                  _OptionGrid(
                    children: [
                      for (final status in TransactionFilterStatus.values)
                        _RadioOption(
                          label: status.label,
                          selected: _status == status,
                          onTap: () => setState(() => _status = status),
                        ),
                    ],
                  ),
                  SizedBox(height: context.dsH(22)),
                  const _SectionLabel('Select categories'),
                  SizedBox(height: context.dsH(12)),
                  _OptionGrid(
                    children: [
                      for (final category in TransactionCategory.values)
                        _RadioOption(
                          label: category.label,
                          selected: _category == category,
                          onTap: () => setState(() => _category = category),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              context.dsW(20),
              context.dsH(12),
              context.dsW(20),
              context.dsH(16),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                BondeButton.primary(
                  label: 'Apply Filter',
                  onPressed: _invalidRange
                      ? null
                      : () => Navigator.pop(
                          context,
                          TransactionFilter(
                            startDate: _start,
                            endDate: _end,
                            direction: _direction,
                            status: _status,
                            category: _category,
                          ),
                        ),
                ),
                SizedBox(height: context.dsH(12)),
                Center(
                  child: TextButton(
                    onPressed: _reset,
                    style: TextButton.styleFrom(foregroundColor: Colors.white),
                    child: Text(
                      'Reset',
                      style: TextStyle(
                        fontSize: context.dsSp(15),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.date,
    required this.onTap,
  });
  final String label;
  final DateTime? date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        label,
        style: TextStyle(
          color: Brand.onSurfaceVariant,
          fontSize: context.dsSp(12),
        ),
      ),
      SizedBox(height: context.dsH(8)),
      Semantics(
        button: true,
        label: label,
        child: InkWell(
          key: ValueKey(label),
          onTap: onTap,
          borderRadius: BorderRadius.circular(context.dsR(14)),
          child: Ink(
            padding: EdgeInsets.symmetric(
              horizontal: context.dsW(12),
              vertical: context.dsH(14),
            ),
            decoration: BoxDecoration(
              color: Brand.surfaceContainer,
              borderRadius: BorderRadius.circular(context.dsR(14)),
              border: Border.all(color: Brand.outline),
            ),
            child: Row(
              children: [
                Icon(Icons.calendar_today_outlined, size: context.dsW(16)),
                SizedBox(width: context.dsW(8)),
                Expanded(
                  child: Text(
                    date == null
                        ? 'DD/MM/YY'
                        : DateFormat('dd/MM/yy').format(date!),
                    style: TextStyle(fontSize: context.dsSp(14)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);
  final String label;
  @override
  Widget build(BuildContext context) => Text(
    label,
    style: TextStyle(
      color: Brand.onSurfaceVariant,
      fontSize: context.dsSp(13),
      fontWeight: FontWeight.w500,
    ),
  );
}

class _OptionGrid extends StatelessWidget {
  const _OptionGrid({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final gap = context.dsW(12);
      return Wrap(
        spacing: gap,
        runSpacing: context.dsH(8),
        children: [
          for (final child in children)
            SizedBox(width: (constraints.maxWidth - gap) / 2, child: child),
        ],
      );
    },
  );
}

class _RadioOption extends StatelessWidget {
  const _RadioOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    checked: selected,
    inMutuallyExclusiveGroup: true,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(context.dsR(8)),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: context.dsH(44)),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: context.dsH(6)),
          child: Row(
            children: [
              Container(
                width: context.dsW(20),
                height: context.dsW(20),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? Brand.primary : Brand.onSurfaceVariant,
                    width: 2,
                  ),
                ),
                child: selected
                    ? Center(
                        child: Container(
                          width: context.dsW(10),
                          height: context.dsW(10),
                          decoration: const BoxDecoration(
                            color: Brand.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      )
                    : null,
              ),
              SizedBox(width: context.dsW(10)),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(fontSize: context.dsSp(14)),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

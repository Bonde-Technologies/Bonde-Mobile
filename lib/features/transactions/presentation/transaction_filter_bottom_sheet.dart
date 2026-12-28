import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/bonde_button.dart';
import '../../../core/widgets/bonde_calendar_picker_dialog.dart';
import '../../approvals/presentation/approval_action_owner.dart';
import '../data/transaction_filter.dart';
import 'transaction_ownership.dart';

Future<TransactionFilter?> showTransactionFilterSheet(
  BuildContext context,
  TransactionFilter initial,
) => showModalBottomSheet<TransactionFilter>(
  context: context,
  isScrollControlled: true,
  useRootNavigator: true,
  useSafeArea: true,
  constraints: BoxConstraints(
    maxHeight: MediaQuery.sizeOf(context).height * 0.92,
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
    extends State<TransactionFilterBottomSheet>
    with TransactionOwnedState<TransactionFilterBottomSheet> {
  bool _closed = false;
  void _close([TransactionFilter? result]) {
    if (_closed ||
        !transactionOwned ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    _closed = true;
    Navigator.pop(context, result);
  }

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
    final owner = ApprovalActionOwner(context);
    try {
      if (!owner.active) return;
      final date = await owner.navigate(
        () => showDialog<DateTime>(
          context: context,
          builder: (_) => BondeCalendarPickerDialog(
            initialDate:
                (start ? _start : _end) ?? _start ?? _end ?? DateTime.now(),
          ),
        ),
      );
      if (date != null && mounted && owner.active) {
        setState(() {
          if (start) {
            _start = date;
          } else {
            _end = date;
          }
        });
      }
    } finally {
      owner.dispose();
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
    color: const Color(0xFF1B1B1D),
    borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
    clipBehavior: Clip.antiAlias,
    child: SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: SizedBox.square(
                      dimension: 44,
                      child: IconButton(
                        tooltip: 'Close filter',
                        padding: EdgeInsets.zero,
                        style: IconButton.styleFrom(
                          backgroundColor: Brand.surfaceContainer,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: _close,
                        icon: const Icon(Icons.close, size: 18),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Filter',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  LayoutBuilder(
                    builder: (context, bounds) {
                      final wideText =
                          MediaQuery.textScalerOf(context).scale(1) > 1.3;
                      final width = wideText
                          ? bounds.maxWidth
                          : (bounds.maxWidth - 14) / 2;
                      return Wrap(
                        spacing: 14,
                        runSpacing: 14,
                        children: [
                          SizedBox(
                            width: width,
                            child: _DateField(
                              label: 'Start date',
                              date: _start,
                              onTap: () => _pickDate(start: true),
                            ),
                          ),
                          SizedBox(
                            width: width,
                            child: _DateField(
                              label: 'End date',
                              date: _end,
                              onTap: () => _pickDate(start: false),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  if (_invalidRange)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(
                        'End date must be on or after start date.',
                        style: TextStyle(color: Brand.error),
                      ),
                    ),
                  const SizedBox(height: 12),
                  const _SectionLabel('Transaction Type'),
                  const SizedBox(height: 12),
                  _OptionGrid(
                    children: [
                      for (final direction in TransactionDirection.values)
                        _RadioOption(
                          label: direction == TransactionDirection.inflow
                              ? 'Inflow'
                              : 'Outflow',
                          selected: _direction == direction,
                          onTap: () => setState(
                            () => _direction = _direction == direction
                                ? null
                                : direction,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const _SectionLabel('Transaction Status'),
                  const SizedBox(height: 12),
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
                  const SizedBox(height: 12),
                  const _SectionLabel('Select categories'),
                  const SizedBox(height: 12),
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
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                BondeButton.primary(
                  label: 'Apply Filter',
                  borderRadius: 28,
                  onPressed: _invalidRange
                      ? null
                      : () => _close(
                          TransactionFilter(
                            startDate: _start,
                            endDate: _end,
                            direction: _direction,
                            status: _status,
                            category: _category,
                          ),
                        ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: TextButton(
                    onPressed: _reset,
                    style: TextButton.styleFrom(foregroundColor: Colors.white),
                    child: const Text(
                      'Reset',
                      style: TextStyle(
                        fontSize: 15,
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
        style: const TextStyle(color: Brand.onSurfaceVariant, fontSize: 12),
      ),
      const SizedBox(height: 8),
      Semantics(
        button: true,
        label: label,
        child: InkWell(
          key: ValueKey(label),
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Ink(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            decoration: BoxDecoration(
              color: Brand.surfaceContainer,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Brand.outline),
            ),
            child: Row(
              children: [
                const Icon(Icons.calendar_today_outlined, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    date == null
                        ? 'DD/MM/YY'
                        : DateFormat('dd/MM/yy').format(date!),
                    style: const TextStyle(fontSize: 14),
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
    style: const TextStyle(
      color: Brand.onSurfaceVariant,
      fontSize: 13,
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
      const gap = 12.0;
      return Wrap(
        spacing: gap,
        runSpacing: 0,
        children: [
          for (final child in children)
            SizedBox(
              width: MediaQuery.textScalerOf(context).scale(1) > 1.3
                  ? constraints.maxWidth
                  : (constraints.maxWidth - gap) / 2,
              child: child,
            ),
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
      borderRadius: BorderRadius.circular(8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Container(
                width: 20,
                height: 20,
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
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(
                            color: Brand.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(label, style: const TextStyle(fontSize: 14)),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

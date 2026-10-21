import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/di/di.dart';
import '../../../core/services/ui_feedback_service.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/bonde_button.dart';
import '../../../core/widgets/bonde_page_skeleton.dart';
import '../../../core/widgets/bonde_scaffold.dart';
import '../../../core/widgets/bonde_segmented_control.dart';
import '../../../core/widgets/bonde_snackbar.dart';
import '../../../core/widgets/bonde_text_field.dart';
import '../../../core/widgets/error_view.dart';
import '../data/wallet_insights.dart';
import '../data/wallet_repository.dart';
import 'wallet_flow_screens.dart';
import 'widgets/wallet_transaction_tile.dart';
import 'widgets/wallet_widgets.dart';

const _categoryColors = [
  Color(0xFF40C4FF),
  Color(0xFFB388FF),
  Brand.primary,
  Color(0xFFC82BF0),
  Color(0xFFFFCBB6),
  Color(0xFF43B02A),
];
Color categoryColor(SpendingCategory category) =>
    _categoryColors[category.index];

class WalletAnalyticsScreen extends StatefulWidget {
  const WalletAnalyticsScreen({
    super.key,
    required this.repository,
    required this.currency,
    this.now,
  });
  final WalletRepository repository;
  final String currency;
  final DateTime? now;
  @override
  State<WalletAnalyticsScreen> createState() => _WalletAnalyticsScreenState();
}

class _WalletAnalyticsScreenState extends State<WalletAnalyticsScreen> {
  List<WalletActivity>? _rows;
  String? _error;
  AnalyticsPeriod _period = AnalyticsPeriod.week;
  int _tab = 0;
  bool _showAll = false;
  bool _categorizing = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rows = await widget.repository.activity();
      if (mounted) {
        setState(() {
          _rows = rows;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Could not load analytics.');
        walletError(e);
      }
    }
  }

  AnalyticsWindow get _window =>
      AnalyticsWindow.forPeriod(_period, widget.now ?? DateTime.now());
  List<WalletActivity> get _current => _rows!
      .where(
        (row) =>
            row.transaction.currency == widget.currency &&
            _window.contains(row.transaction.createdAt.toLocal()),
      )
      .toList();
  int _sum(Iterable<WalletActivity> rows) => rows
      .where((row) => row.isSpend)
      .fold(0, (sum, row) => sum + moneyMinor(row.transaction.amount));
  Future<void> _categorize(WalletActivity row) async {
    if (_categorizing) return;
    final category = await showModalBottomSheet<SpendingCategory>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const WalletCategorySheet(),
    );
    if (category == null || !mounted) return;
    setState(() => _categorizing = true);
    try {
      await widget.repository.categorize(row.transaction.id, category);
      if (!mounted) return;
      await _load();
      walletRevision.value++;
      getIt<UiFeedbackService>().showSnackBar(
        'Transaction categorized',
        type: FeedbackType.success,
      );
    } catch (e) {
      if (mounted) walletError(e);
    } finally {
      if (mounted) setState(() => _categorizing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final spent = _rows == null ? 0 : _window.spend(_rows!, widget.currency);
    final previous = _rows == null
        ? 0
        : _window.spend(_rows!, widget.currency, previous: true);
    final change = previous == 0
        ? null
        : ((spent - previous) * 100 / previous).abs().round();
    final periodName = _period.name;
    return BondeScaffold(
      title: _tab == 0 ? 'Analytics' : 'Categories',
      leading: _tab == 1
          ? IconButton(
              tooltip: 'Back to analytics',
              onPressed: () => setState(() => _tab = 0),
              icon: const Icon(Icons.arrow_back_ios_new, size: 18),
            )
          : null,
      body: _rows == null
          ? _error != null
                ? ErrorView(message: _error!, onRetry: _load)
                : const BondePageSkeleton()
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  if (_tab == 0) ...[
                    BondeSegmentedTabs(
                      selectedColor: Brand.primary,
                      selectedTextColor: Colors.white,
                      backgroundColor: Brand.surfaceContainer,
                      radius: 12,
                      segmentRadius: 10,
                      options: const [
                        BondeSegmentOption('Week'),
                        BondeSegmentOption('Month'),
                        BondeSegmentOption('Year'),
                      ],
                      selectedIndex: _period.index,
                      onChanged: (value) => setState(
                        () => _period = AnalyticsPeriod.values[value],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      walletMoney(moneyDecimal(spent), widget.currency),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (change != null)
                          Icon(
                            spent > previous
                                ? Icons.arrow_drop_up
                                : Icons.arrow_drop_down,
                            color: spent > previous
                                ? Brand.primary
                                : Brand.success,
                            size: 16,
                          ),
                        Flexible(
                          child: Text(
                            change == null
                                ? 'No spending recorded last $periodName'
                                : spent == previous
                                ? 'Same spending as last $periodName'
                                : 'You spent $change% ${spent > previous ? 'more' : 'less'} than last $periodName',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Brand.onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    if (_tab == 0)
                      _bars()
                    else
                      SizedBox(
                        height: 200,
                        child: Center(
                          child: SizedBox.square(
                            dimension: 200,
                            child: CustomPaint(
                              painter: WalletDonutPainter(
                                values: [
                                  for (final category
                                      in SpendingCategory.values)
                                    _sum(
                                      _current.where(
                                        (row) => row.category == category,
                                      ),
                                    ),
                                  _sum(
                                    _current.where(
                                      (row) => row.category == null,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        for (final (index, label) in [
                          (0, 'Transactions'),
                          (1, 'Categories'),
                        ])
                          Expanded(
                            child: TextButton(
                              style: TextButton.styleFrom(
                                foregroundColor: _tab == index
                                    ? Brand.primary
                                    : Colors.white,
                                shape: const RoundedRectangleBorder(),
                              ),
                              onPressed: () => setState(() {
                                _tab = index;
                                _showAll = false;
                              }),
                              child: Column(
                                children: [
                                  Text(
                                    label,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Container(
                                    height: 2,
                                    color: _tab == index
                                        ? Brand.primary
                                        : Colors.transparent,
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                  ],
                  if (_tab == 0) ..._transactionList() else ..._categories(),
                  if (_error != null)
                    ErrorView(message: _error!, onRetry: _load, compact: true),
                ],
              ),
            ),
    );
  }

  Widget _bars() {
    final count = switch (_period) {
      AnalyticsPeriod.week => 7,
      AnalyticsPeriod.month =>
        (DateTime(_window.start.year, _window.start.month + 1, 0).day / 7)
            .ceil(),
      AnalyticsPeriod.year => 12,
    };
    final buckets = List<int>.filled(count, 0);
    for (final row in _current.where((row) => row.isSpend)) {
      final date = row.transaction.createdAt.toLocal();
      final index = switch (_period) {
        AnalyticsPeriod.week => date.weekday - 1,
        AnalyticsPeriod.month => (date.day - 1) ~/ 7,
        AnalyticsPeriod.year => date.month - 1,
      };
      buckets[index] += moneyMinor(row.transaction.amount);
    }
    final maxValue = buckets.fold<int>(
      0,
      (largest, value) => math.max(largest, value),
    );
    final highlighted = (widget.now ?? DateTime.now());
    final active = switch (_period) {
      AnalyticsPeriod.week => highlighted.weekday - 1,
      AnalyticsPeriod.month => (highlighted.day - 1) ~/ 7,
      AnalyticsPeriod.year => highlighted.month - 1,
    };
    return SizedBox(
      height: 200,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < count; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Tooltip(
                  message: walletMoney(
                    moneyDecimal(buckets[i]),
                    widget.currency,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Container(
                        height: maxValue == 0
                            ? 2
                            : 2 + (buckets[i] / maxValue) * 158,
                        width: _period == AnalyticsPeriod.year ? 20 : 38,
                        decoration: BoxDecoration(
                          color: i == active
                              ? Brand.primary
                              : const Color(0xFFFFDAB9),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      const SizedBox(height: 8),
                      FittedBox(
                        child: Text(
                          switch (_period) {
                            AnalyticsPeriod.week => [
                              'Mon',
                              'Tue',
                              'Wed',
                              'Thu',
                              'Fri',
                              'Sat',
                              'Sun',
                            ][i],
                            AnalyticsPeriod.month =>
                              '${i * 7 + 1}–${math.min(i * 7 + 7, DateTime(_window.start.year, _window.start.month + 1, 0).day)}',
                            AnalyticsPeriod.year => DateFormat(
                              'MMM',
                            ).format(DateTime(_window.start.year, i + 1)),
                          },
                          style: TextStyle(
                            fontSize: 11,
                            color: i == active
                                ? Brand.primary
                                : Brand.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _transactionList() => [
    Row(
      children: [
        const Expanded(
          child: Text(
            'Recent transaction',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
        TextButton(
          onPressed: () => setState(() => _showAll = !_showAll),
          child: Text(_showAll ? 'Show less' : 'View all'),
        ),
      ],
    ),
    const SizedBox(height: 12),
    if (_current.isEmpty)
      const WalletPanel(
        child: Text(
          'No transactions in this period',
          textAlign: TextAlign.center,
        ),
      ),
    for (final row in _showAll ? _current : _current.take(5))
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: walletTransactionTile(row.transaction),
      ),
  ];
  List<Widget> _categories() {
    final total = _sum(_current);
    final grouped = [
      for (final category in SpendingCategory.values)
        (category, _sum(_current.where((row) => row.category == category))),
    ];
    grouped.sort((a, b) => b.$2.compareTo(a.$2));
    final uncategorized = _current
        .where((row) => row.isSpend && row.category == null)
        .toList();
    return [
      if (total == 0)
        const WalletPanel(
          child: Text(
            'No spending in this period',
            textAlign: TextAlign.center,
          ),
        ),
      for (final (category, value) in grouped.where((row) => row.$2 > 0))
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: WalletPanel(
            child: Column(
              children: [
                Row(
                  children: [
                    Image.asset(
                      category.asset,
                      width: 20,
                      height: 20,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        category.label,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Flexible(
                      child: Text(
                        walletMoney(moneyDecimal(value), widget.currency),
                        style: TextStyle(
                          color: categoryColor(category),
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${(value * 100 / total).round()}%',
                      style: const TextStyle(
                        color: Brand.onSurfaceVariant,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: total == 0 ? 0 : value / total,
                  color: categoryColor(category),
                  backgroundColor: Brand.surfaceContainerHigh,
                  minHeight: 4,
                ),
              ],
            ),
          ),
        ),
      const SizedBox(height: 24),
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [
          const Text(
            'Uncategorized',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Brand.primary.withValues(alpha: .15),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '${uncategorized.length} Action Required',
              style: const TextStyle(
                color: Brand.primary,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      if (uncategorized.isEmpty)
        const WalletPanel(
          child: Text('All spending in this period is categorized.'),
        ),
      for (final row in uncategorized)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: WalletPanel(
            border: const BorderSide(color: Color(0xFF2C2C2E)),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        row.transaction.title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        walletMoney(row.transaction.amount, widget.currency),
                        style: const TextStyle(
                          color: Brand.onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Brand.primary,
                    backgroundColor: Brand.primary.withValues(alpha: .06),
                    minimumSize: const Size(104, 40),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    side: const BorderSide(color: Brand.primary),
                  ),
                  onPressed: _categorizing ? null : () => _categorize(row),
                  child: const Text(
                    'Categorize',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ),
    ];
  }
}

class WalletDonutPainter extends CustomPainter {
  WalletDonutPainter({required this.values});
  final List<int> values;
  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<int>(0, (sum, value) => sum + value);
    final rect = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: size.width - 24,
      height: size.height - 24,
    );
    if (total == 0) {
      canvas.drawOval(
        rect,
        Paint()
          ..color = Brand.surfaceContainerHigh
          ..style = PaintingStyle.stroke
          ..strokeWidth = 24,
      );
      return;
    }
    var start = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      if (values[i] == 0) continue;
      final sweep = 2 * math.pi * values[i] / total;
      canvas.drawArc(
        rect,
        start,
        sweep,
        false,
        Paint()
          ..color = i < _categoryColors.length
              ? _categoryColors[i]
              : Brand.onSurfaceVariant
          ..style = PaintingStyle.stroke
          ..strokeWidth = 24,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant WalletDonutPainter old) =>
      !listEquals(old.values, values);
}

bool listEquals(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

class WalletCategorySheet extends StatefulWidget {
  const WalletCategorySheet({super.key});
  @override
  State<WalletCategorySheet> createState() => _WalletCategorySheetState();
}

class _WalletCategorySheetState extends State<WalletCategorySheet> {
  final _search = TextEditingController();
  SpendingCategory? _selected;
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Container(
      height: MediaQuery.sizeOf(context).height * .85,
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: Brand.surfaceContainer,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              tooltip: 'Close',
              style: IconButton.styleFrom(
                backgroundColor: Brand.surfaceContainerHigh,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close, size: 16),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Choose Category',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          const Text(
            'Select a spending category for this transaction.',
            style: TextStyle(color: Brand.onSurfaceVariant, fontSize: 12),
          ),
          const SizedBox(height: 16),
          BondeTextField(
            controller: _search,
            hint: 'Search Category',
            prefixIcon: Icons.search,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: LayoutBuilder(
              builder: (context, bounds) => SingleChildScrollView(
                child: Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final category in SpendingCategory.values.where(
                      (category) => category.label.toLowerCase().contains(
                        _search.text.toLowerCase(),
                      ),
                    ))
                      SizedBox(
                        width: (bounds.maxWidth - 12) / 2,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.all(12),
                            backgroundColor: Brand.surfaceContainerHigh,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            side: BorderSide(
                              color: _selected == category
                                  ? Brand.primary
                                  : Brand.outline,
                              width: _selected == category ? 1.5 : 1,
                            ),
                          ),
                          onPressed: () => setState(() => _selected = category),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: _selected == category
                                      ? Brand.primary
                                      : Brand.surfaceContainer,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Image.asset(
                                  category.asset,
                                  width: 16,
                                  height: 16,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  category.label,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          BondeButton.primary(
            label: 'Done',
            onPressed: _selected == null
                ? null
                : () => Navigator.pop(context, _selected),
          ),
          const SizedBox(height: 10),
        ],
      ),
    ),
  );
}

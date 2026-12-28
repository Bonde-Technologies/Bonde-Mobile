import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:bonde/core/widgets/bonde_page_skeleton.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'package:bonde/core/widgets/bonde_snackbar.dart';
import 'package:bonde/core/widgets/error_view.dart';
import 'package:bonde/features/cards/presentation/card_assets.dart';
import '../data/wallet_insights.dart';
import '../data/wallet_repository.dart';
import 'wallet_flow_screens.dart';
import 'widgets/wallet_widgets.dart';

class WalletBudgetScreen extends StatefulWidget {
  const WalletBudgetScreen({super.key, required this.repository});
  final WalletRepository repository;
  @override
  State<WalletBudgetScreen> createState() => _WalletBudgetScreenState();
}

class _WalletBudgetScreenState extends State<WalletBudgetScreen> {
  WalletBudget? _budget;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final budget = await widget.repository.budget();
      if (mounted) {
        setState(() {
          _budget = budget;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Could not load your budget.');
        walletError(e);
      }
    }
  }

  Future<void> _edit() async {
    final saved = await walletPush<bool>(
      context,
      EditWalletBudgetScreen(repository: widget.repository, budget: _budget!),
    );
    if (saved == true && mounted) await _load();
  }

  Future<void> _allocation(WalletAllocation allocation) async {
    await walletPush<void>(
      context,
      WalletAllocationScreen(
        repository: widget.repository,
        allocation: allocation,
        currency: _budget!.currency,
      ),
    );
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) => BondeScaffold(
    title: 'Budget',
    actions: [
      Padding(
        padding: const EdgeInsets.only(right: 16),
        child: IconButton(
          tooltip: 'Edit monthly budget',
          style: IconButton.styleFrom(
            backgroundColor: Brand.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          onPressed: _budget == null ? null : _edit,
          icon: const Icon(Icons.edit_outlined, size: 18),
        ),
      ),
    ],
    body: _budget == null
        ? _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : const BondePageSkeleton()
        : RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                WalletBudgetSummary(budget: _budget!),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFE8E0),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Brand.primary,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Image.asset(
                          'assets/icons/wallet/calendar.png',
                          width: 20,
                          height: 20,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${_budget!.daysRemaining} days remaining',
                              style: const TextStyle(
                                color: Brand.primary,
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Resets on ${DateFormat('MMMM d, yyyy').format(_budget!.resetAt.toLocal())}',
                              style: const TextStyle(
                                color: Colors.black87,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Allocations',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Budget distributed across your cards',
                  style: TextStyle(color: Brand.onSurfaceVariant, fontSize: 13),
                ),
                const SizedBox(height: 16),
                if (_budget!.allocations.isEmpty)
                  const WalletPanel(
                    child: Text(
                      'No card allocations yet. Set a monthly limit in your card rules.',
                    ),
                  ),
                for (final allocation in _budget!.allocations)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => _allocation(allocation),
                        child: WalletPanel(
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 48,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      color: CardAssets.variantColor(
                                        allocation.variant,
                                      ),
                                      borderRadius: BorderRadius.circular(6),
                                      image: const DecorationImage(
                                        image: AssetImage(
                                          'assets/images/card/card_pattern.png',
                                        ),
                                        fit: BoxFit.cover,
                                        colorFilter: ColorFilter.mode(
                                          Colors.white,
                                          BlendMode.srcIn,
                                        ),
                                      ),
                                    ),
                                    padding: const EdgeInsets.all(4),
                                    alignment: Alignment.bottomLeft,
                                    child: Text(
                                      allocation.last4,
                                      style: const TextStyle(
                                        fontSize: 8,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          allocation.name,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        Text(
                                          '${walletMoney(allocation.spent, _budget!.currency)} / ${walletMoney(allocation.limit, _budget!.currency)}',
                                          style: const TextStyle(
                                            color: Brand.onSurfaceVariant,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(Icons.chevron_right, size: 18),
                                ],
                              ),
                              const SizedBox(height: 12),
                              LinearProgressIndicator(
                                value: allocation.progress,
                                color: Brand.primary,
                                backgroundColor: Brand.surfaceContainerHigh,
                                minHeight: 4,
                              ),
                              const SizedBox(height: 8),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  '${allocation.percent}% used',
                                  style: const TextStyle(
                                    color: Brand.onSurfaceVariant,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                if (_error != null)
                  ErrorView(message: _error!, onRetry: _load, compact: true),
              ],
            ),
          ),
  );
}

class WalletBudgetSummary extends StatelessWidget {
  const WalletBudgetSummary({super.key, required this.budget});
  final WalletBudget budget;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Brand.primary, Brand.primaryDarker],
      ),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'TOTAL MONTHLY BUDGET',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 8),
              FittedBox(
                child: Text(
                  budget.limit == null
                      ? 'Not set'
                      : walletMoney(budget.limit!, budget.currency),
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${walletMoney(budget.spent, budget.currency)} used',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        SizedBox.square(
          dimension: 64,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox.expand(
                child: CircularProgressIndicator(
                  value: budget.progress,
                  strokeWidth: 8,
                  color: Colors.white,
                  backgroundColor: Colors.white24,
                ),
              ),
              Text(
                budget.limit == null ? '—' : '${budget.percent}%',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class EditWalletBudgetScreen extends StatefulWidget {
  const EditWalletBudgetScreen({
    super.key,
    required this.repository,
    required this.budget,
  });
  final WalletRepository repository;
  final WalletBudget budget;
  @override
  State<EditWalletBudgetScreen> createState() => _EditWalletBudgetScreenState();
}

class _EditWalletBudgetScreenState extends State<EditWalletBudgetScreen> {
  bool _busy = false;
  Future<void> _save(String amount) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final budget = await widget.repository.updateBudget(amount);
      if (!mounted) return;
      setState(() => _busy = false);
      walletRevision.value++;
      getIt<UiFeedbackService>().showSnackBar(
        'Monthly budget updated',
        type: FeedbackType.success,
      );
      await showWalletSheet<void>(
        context,
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/icons/wallet/budget_updated.png',
              width: BondeMetrics.sheetIconSize(context),
              height: BondeMetrics.sheetIconSize(context),
            ),
            const SizedBox(height: 16),
            const Text(
              'Budget Updated',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text.rich(
              TextSpan(
                text: 'Your monthly budget has been successfully updated to ',
                children: [
                  TextSpan(
                    text: walletMoney(budget.limit!, budget.currency),
                    style: const TextStyle(color: Colors.white),
                  ),
                ],
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Brand.onSurfaceVariant,
                fontSize: 13,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
            BondeButton.primary(
              label: 'Back to budget',
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) walletError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: BondeScaffold(
      title: 'Budget',
      body: _MonthlyBudgetEditor(
        budget: widget.budget,
        busy: _busy,
        onContinue: _save,
      ),
    ),
  );
}

class _MonthlyBudgetEditor extends StatefulWidget {
  const _MonthlyBudgetEditor({
    required this.budget,
    required this.busy,
    required this.onContinue,
  });
  final WalletBudget budget;
  final bool busy;
  final ValueChanged<String> onContinue;
  @override
  State<_MonthlyBudgetEditor> createState() => _MonthlyBudgetEditorState();
}

class _MonthlyBudgetEditorState extends State<_MonthlyBudgetEditor> {
  static String displayAmount(String amount) {
    if (amount.isEmpty) return '';
    final parts = amount.replaceAll(',', '').split('.');
    final whole = parts.first.isEmpty ? '0' : parts.first;
    final grouped = whole.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );
    return parts.length == 1 ? grouped : '$grouped.${parts.last}';
  }

  late final controller = TextEditingController(
    text: displayAmount(
      (widget.budget.limit ?? '').replaceFirst(RegExp(r'\.00$'), ''),
    ),
  );
  int get minor {
    final raw = controller.text.replaceAll(',', '');
    return raw.isEmpty ? 0 : moneyMinor(raw.startsWith('.') ? '0$raw' : raw);
  }

  TextEditingValue formatAmount(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final raw = newValue.text.replaceAll(',', '');
    if (!RegExp(r'^\d{0,9}(\.\d{0,2})?$').hasMatch(raw)) return oldValue;
    final formatted = displayAmount(raw);
    final caret = newValue.selection.extentOffset.clamp(
      0,
      newValue.text.length,
    );
    var logicalOffset = newValue.text
        .substring(0, caret)
        .replaceAll(',', '')
        .length;
    if (raw.startsWith('.')) logicalOffset++;
    var offset = 0, seen = 0;
    while (offset < formatted.length && seen < logicalOffset) {
      if (formatted[offset] != ',') seen++;
      offset++;
    }
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: offset),
    );
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              WalletPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Current monthly budget',
                      style: TextStyle(
                        color: Brand.onSurfaceVariant,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      widget.budget.limit == null
                          ? 'Not set'
                          : walletMoney(
                              widget.budget.limit!,
                              widget.budget.currency,
                            ),
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              WalletPanel(
                border: const BorderSide(color: Color(0xFF353537)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'New Monthly Budget',
                      style: TextStyle(
                        color: Brand.onSurfaceVariant,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      key: const ValueKey('new-monthly-budget'),
                      controller: controller,
                      enabled: !widget.busy,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      textInputAction: TextInputAction.done,
                      inputFormatters: [
                        TextInputFormatter.withFunction(formatAmount),
                      ],
                      onChanged: (_) => setState(() {}),
                      style: const TextStyle(fontSize: 22),
                      cursorColor: Brand.primary,
                      decoration: InputDecoration(
                        hintText: '0.00',
                        prefixStyle: const TextStyle(fontSize: 22),
                        prefixText: widget.budget.currency == 'NGN'
                            ? '₦'
                            : '${widget.budget.currency} ',
                        filled: true,
                        fillColor: Brand.primary.withValues(alpha: .08),
                        contentPadding: const EdgeInsets.all(16),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: Brand.primary.withValues(alpha: .7),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Brand.primary,
                            width: 1.5,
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
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: BondeButton.primary(
          label: 'Continue',
          borderRadius: 28,
          isLoading: widget.busy,
          onPressed: widget.busy || minor <= 0
              ? null
              : () => widget.onContinue(moneyDecimal(minor)),
        ),
      ),
    ],
  );
}

class WalletAllocationScreen extends StatefulWidget {
  const WalletAllocationScreen({
    super.key,
    required this.repository,
    required this.allocation,
    required this.currency,
  });
  final WalletRepository repository;
  final WalletAllocation allocation;
  final String currency;
  @override
  State<WalletAllocationScreen> createState() => _WalletAllocationScreenState();
}

class _WalletAllocationScreenState extends State<WalletAllocationScreen> {
  late WalletAllocation _allocation = widget.allocation;
  Future<void> _edit() async {
    final saved = await context.push<bool>(
      AppRoutes.editCardRules.withArg(_allocation.id),
    );
    if (saved != true || !mounted) return;
    try {
      final budget = await widget.repository.budget();
      if (!mounted) return;
      final matching = budget.allocations.where(
        (allocation) => allocation.id == _allocation.id,
      );
      if (matching.isEmpty) {
        Navigator.pop(context);
        return;
      }
      setState(() => _allocation = matching.first);
      walletRevision.value++;
    } catch (e) {
      if (mounted) walletError(e);
    }
  }

  @override
  Widget build(BuildContext context) => BondeScaffold(
    title: 'Budget Allocation',
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        WalletPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Card Name',
                style: TextStyle(color: Brand.onSurfaceVariant, fontSize: 12),
              ),
              const SizedBox(height: 4),
              Text(
                _allocation.name,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Divider(height: 32),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Allocated budget',
                          style: TextStyle(
                            color: Brand.onSurfaceVariant,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          walletMoney(_allocation.limit, widget.currency),
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Edit allocation rules',
                    onPressed: _edit,
                    icon: const Icon(
                      Icons.edit_outlined,
                      color: Brand.primary,
                      size: 20,
                    ),
                  ),
                ],
              ),
              const Divider(height: 32),
              WalletDetailRow(
                'Spent',
                walletMoney(_allocation.spent, widget.currency),
              ),
              WalletDetailRow(
                'Remaining',
                walletMoney(_allocation.remaining, widget.currency),
              ),
              const SizedBox(height: 12),
              LinearProgressIndicator(
                value: _allocation.progress,
                color: Brand.primary,
                backgroundColor: Brand.surfaceContainerHigh,
                minHeight: 6,
              ),
              const SizedBox(height: 8),
              Text(
                '${_allocation.percent}% used',
                style: const TextStyle(
                  color: Brand.onSurfaceVariant,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/errors/api_failure.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/bonde_button.dart';
import '../../../core/widgets/bonde_page_skeleton.dart';
import '../../approvals/presentation/approval_action_owner.dart';
import '../../cards/presentation/card_assets.dart';
import '../data/wallet_insights.dart';
import '../data/wallet_repository.dart';
import 'wallet_flow_screens.dart';
import 'wallet_ownership.dart';
import 'widgets/wallet_widgets.dart';

class WalletBudgetScreen extends StatefulWidget {
  const WalletBudgetScreen({super.key, required this.repository});
  final WalletRepository repository;
  @override
  State<WalletBudgetScreen> createState() => _WalletBudgetScreenState();
}

class _WalletBudgetScreenState extends State<WalletBudgetScreen>
    with WalletOwnedState<WalletBudgetScreen> {
  WalletBudget? _budget;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final request = beginWalletRead();

    try {
      final budget = await widget.repository.budget();
      if (walletReadCurrent(request)) {
        setState(() {
          _budget = budget;
          _error = null;
        });
      }
    } catch (e) {
      if (walletReadCurrent(request)) {
        setState(() => _error = 'Could not load your budget.');
      }
    }
  }

  Future<void> _edit() async {
    await walletPush<bool>(
      context,
      EditWalletBudgetScreen(repository: widget.repository, budget: _budget!),
    );
    if (walletOwned) await _load();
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
    if (walletOwned) await _load();
  }

  @override
  Widget build(BuildContext context) => WalletScaffold(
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
              ? WalletErrorView(message: _error!, onRetry: _load)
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
                    color: const Color(0xFFFFC9B2),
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
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        Text(
                                          '${walletMoney(allocation.spent, _budget!.currency)} / ${walletMoney(allocation.limit, _budget!.currency)}',
                                          style: const TextStyle(
                                            fontFamily: 'Inter',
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
                  WalletErrorView(
                    message: _error!,
                    onRetry: _load,
                    compact: true,
                  ),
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
        colors: [Color(0xFFFF4B00), Color(0xFFC83800)],
      ),
      borderRadius: BorderRadius.circular(16),
    ),
    child: LayoutBuilder(
      builder: (context, bounds) {
        final ring = SizedBox.square(
          dimension: 64,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox.expand(
                child: CircularProgressIndicator(
                  value: budget.progress,
                  strokeWidth: 7,
                  color: const Color(0xFFFFC9B2),
                  backgroundColor: Colors.black26,
                ),
              ),
              Text(
                budget.limit == null ? '—' : '${budget.percent}%',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );
        final summary = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'TOTAL MONTHLY BUDGET',
              style: TextStyle(color: Colors.white70, fontSize: 11),
            ),
            const SizedBox(height: 8),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              runSpacing: 6,
              children: [
                Text(
                  walletMoney(budget.spent, budget.currency),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  budget.limit == null
                      ? 'No monthly target set'
                      : 'of ${walletMoney(budget.limit!, budget.currency)} used',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ],
        );
        return MediaQuery.textScalerOf(context).scale(1) > 1.5
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [summary, const SizedBox(height: 16), ring],
              )
            : Row(
                children: [
                  Expanded(child: summary),
                  const SizedBox(width: 16),
                  ring,
                ],
              );
      },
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

class _EditWalletBudgetScreenState extends State<EditWalletBudgetScreen>
    with WalletOwnedState<EditWalletBudgetScreen> {
  bool _busy = false;
  Future<void> _save(String amount) async {
    if (_busy || !walletOwned) return;
    final owner = ApprovalActionOwner(context);
    if (!owner.active) {
      owner.dispose();
      return;
    }
    setState(() => _busy = true);
    try {
      final budget = await withApprovalAction(
        owner,
        () => widget.repository.updateBudget(amount),
      );
      if (!mounted || !owner.active) return;
      if (budget.limit != amount || budget.currency != widget.budget.currency) {
        throw const ApiFailure(
          kind: FailureKind.server,
          message:
              'The budget response could not be confirmed. Reopen Budget to check the current target.',
        );
      }
      walletRevision.value++;
      await owner.navigate(
        () => showWalletActionSheet<bool>(
          context,
          (close) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/icons/wallet/budget_updated.png',
                width: BondeMetrics.sheetIconSize(context),
                height: BondeMetrics.sheetIconSize(context),
              ),
              const SizedBox(height: 20),
              const Text(
                'Budget Updated',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              Text(
                'Your monthly planning budget has been updated to ${walletMoney(budget.limit!, budget.currency)}. Card spending controls remain in card rules.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 14,
                  height: 1.5,
                  color: Brand.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
              BondeButton.primary(
                label: 'Back to budget',
                borderRadius: 28,
                onPressed: () => close(true),
              ),
            ],
          ),
        ),
      );
      if (mounted && owner.active) Navigator.pop(context, true);
    } catch (e) {
      if (owner.active) walletError(e);
    } finally {
      owner.dispose();
      if (walletOwned) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: WalletScaffold(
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

class _MonthlyBudgetEditorState extends State<_MonthlyBudgetEditor>
    with WalletOwnedState<_MonthlyBudgetEditor> {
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
                        fontFamily: 'Inter',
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
                      style: const TextStyle(fontFamily: 'Inter', fontSize: 22),
                      cursorColor: Brand.primary,
                      decoration: InputDecoration(
                        hintText: '0.00',
                        prefixStyle: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 22,
                        ),
                        prefixText: widget.budget.currency == 'NGN'
                            ? '₦'
                            : widget.budget.currency == 'USD'
                            ? r'$'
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
          label: widget.busy ? 'Updating budget…' : 'Continue',
          borderRadius: 28,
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

class _WalletAllocationScreenState extends State<WalletAllocationScreen>
    with WalletOwnedState<WalletAllocationScreen> {
  late WalletAllocation _allocation = widget.allocation;
  bool _editing = false;
  Future<void> _edit() async {
    if (_editing || !walletOwned) return;
    final owner = ApprovalActionOwner(context);
    if (!owner.active) {
      owner.dispose();
      return;
    }
    setState(() => _editing = true);
    try {
      await owner.navigate(
        () =>
            context.push<bool>(AppRoutes.editCardRules.withArg(_allocation.id)),
      );
      if (!mounted || !owner.active) return;
      final budget = await widget.repository.budget();
      if (!mounted || !owner.active) return;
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
      if (owner.active) walletError(e);
    } finally {
      owner.dispose();
      if (walletOwned) setState(() => _editing = false);
    }
  }

  @override
  Widget build(BuildContext context) => WalletScaffold(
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
                    onPressed: _editing ? null : _edit,
                    icon: const Icon(
                      Icons.edit_outlined,
                      color: Brand.primary,
                      size: 20,
                    ),
                  ),
                ],
              ),
              const Divider(height: 32),
              LayoutBuilder(
                builder: (context, bounds) => Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: [
                    for (final row in [
                      ('Spent', _allocation.spent),
                      ('Remaining', _allocation.remaining),
                    ])
                      SizedBox(
                        width: MediaQuery.textScalerOf(context).scale(1) > 1.3
                            ? bounds.maxWidth
                            : (bounds.maxWidth - 16) / 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              row.$1,
                              style: const TextStyle(
                                color: Brand.onSurfaceVariant,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              walletMoney(row.$2, widget.currency),
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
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

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_balance_card.dart';
import 'package:bonde/core/widgets/bonde_page_skeleton.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'package:bonde/core/widgets/bonde_status_chip.dart';
import 'package:bonde/core/widgets/error_view.dart';
import 'package:bonde/features/finance/finance_handoff_owner.dart';
import 'package:bonde/features/finance/finance_setup_screen.dart';
import 'package:bonde/features/home/data/home_models.dart';
import '../data/wallet_insights.dart';
import '../data/wallet_repository.dart';
import 'wallet_analytics_screen.dart';
import 'wallet_budget_screen.dart';
import 'wallet_flow_screens.dart';
import 'widgets/wallet_transaction_tile.dart';
import 'widgets/wallet_widgets.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key, this.repository});
  final WalletRepository? repository;
  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen>
    with WidgetsBindingObserver {
  late final _repo = widget.repository ?? walletRepository();
  Map<String, dynamic>? _wallet;
  List<HomeTransaction> _transactions = [];
  WalletBudget? _budget;
  String? _budgetError;
  String? _error;
  bool _loading = false;
  Map<String, dynamic>? _banking;
  FinanceHandoffOwner? _bankingIntent;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    walletRevision.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    _bankingIntent?.dispose();
    WidgetsBinding.instance.removeObserver(this);
    walletRevision.removeListener(_load);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    if (_loading) return;
    _loading = true;
    try {
      final wallet = await _repo.wallet();
      if (!mounted) return;
      setState(() {
        _wallet = wallet;
        _error = null;
      });
      await Future.wait<void>([
        () async {
          try {
            final overview = await _repo.bankingOverview();
            if (mounted) {
              setState(
                () => _banking =
                    overview['customer'] as Map<String, dynamic>? ?? {},
              );
            }
          } catch (_) {
            if (mounted) setState(() => _banking = null);
          }
        }(),
        () async {
          try {
            final transactions = await _repo.transactions();
            if (mounted) setState(() => _transactions = transactions);
          } catch (e) {
            if (mounted) walletError(e);
          }
        }(),
        () async {
          try {
            final budget = await _repo.budget();
            if (mounted) {
              setState(() {
                _budget = budget;
                _budgetError = null;
              });
            }
          } catch (e) {
            if (mounted) {
              setState(() => _budgetError = 'Monthly budget unavailable');
              walletError(e);
            }
          }
        }(),
      ]);
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is ApiFailure
              ? e.message
              : 'Could not load your wallet.',
        );
        walletError(e);
      }
    } finally {
      _loading = false;
    }
  }

  Future<void> _open(String route) async {
    await context.push(route);
    if (mounted) await _load();
  }

  Widget _action(String name, String asset, VoidCallback onTap) => Expanded(
    child: Column(
      children: [
        SizedBox.square(
          dimension: context.dsW(60),
          child: IconButton(
            tooltip: name,
            style: IconButton.styleFrom(
              backgroundColor: Brand.surfaceContainer,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            onPressed: onTap,
            icon: Image.asset(
              'assets/icons/wallet/$asset.png',
              width: context.dsW(26),
              height: context.dsW(26),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          name,
          style: const TextStyle(fontSize: 12),
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
  @override
  Widget build(BuildContext context) => BondeScaffold(
    showBack: false,
    body: _wallet == null
        ? _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : const BondePageSkeleton()
        : RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.all(context.dsW(16)),
              children: [
                BondeBalanceCard(
                  label: 'Available Wallet Balance',
                  balance: walletMoney(
                    _wallet!['balance'] as String,
                    _wallet!['currency'] as String,
                  ),
                  showFooter: false,
                  gain: '',
                  tag: null,
                ),
                const SizedBox(height: 12),
                Semantics(
                  button: true,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () async {
                      if (_bankingIntent?.owned ?? false) return;
                      _bankingIntent?.dispose();
                      final owner = _bankingIntent = FinanceHandoffOwner(
                        context,
                      );
                      if (!owner.active) {
                        owner.dispose();
                        return;
                      }
                      try {
                        await owner.navigate<void>(
                          () => walletPush<void>(
                            context,
                            FinanceSetupScreen(onAbandoned: owner.retire),
                          ),
                        );
                        if (mounted && owner.active) await _load();
                      } finally {
                        owner.dispose();
                      }
                    },
                    child: WalletPanel(
                      child: Row(
                        children: [
                          const Icon(
                            Icons.verified_user_outlined,
                            color: Brand.primary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Banking verification',
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                const SizedBox(height: 6),
                                BondeStatusChip(
                                  label: _banking == null
                                      ? 'Check status'
                                      : _banking!['bankStatus'] == 'READY'
                                      ? 'Verified'
                                      : _banking!['bankStatus'] == 'PROCESSING'
                                      ? 'Processing'
                                      : 'Action required',
                                  color: _banking?['bankStatus'] == 'READY'
                                      ? Brand.success
                                      : Brand.warning,
                                  compact: true,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _banking?['bankStatus'] == 'READY'
                                      ? 'View bank account and card setup'
                                      : 'Verify your identity to receive deposits',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    _action(
                      'Fund wallet',
                      'fund_wallet',
                      () => _open(AppRoutes.fundWallet),
                    ),
                    _action(
                      'Withdraw',
                      'withdraw',
                      () => _open(AppRoutes.withdrawWallet),
                    ),
                    _action(
                      'Budgeting',
                      'budgeting',
                      () => walletPush<void>(
                        context,
                        WalletBudgetScreen(repository: _repo),
                      ),
                    ),
                    _action(
                      'Analytics',
                      'analytics',
                      () => walletPush<void>(
                        context,
                        WalletAnalyticsScreen(
                          repository: _repo,
                          currency: _wallet!['currency'] as String,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                WalletPanel(
                  child: Row(
                    children: [
                      _breakdown(
                        'Available',
                        _wallet!['balance'] as String,
                        Brand.success,
                      ),
                      _breakdown(
                        'Pending',
                        _total(
                          _transactions.where(
                            (e) =>
                                e.type == HomeTransactionType.deposit &&
                                e.status == HomeTransactionStatus.pending &&
                                e.currency == _wallet!['currency'],
                          ),
                        ),
                        Brand.warning,
                      ),
                      _breakdown(
                        'Reserved',
                        _total(
                          _transactions.where(
                            (e) =>
                                e.type == HomeTransactionType.withdrawal &&
                                e.status == HomeTransactionStatus.pending &&
                                e.currency == _wallet!['currency'],
                          ),
                        ),
                        Brand.info,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _budget != null
                    ? WalletSpendingPanel(budget: _budget!)
                    : WalletPanel(
                        child: _budgetError != null
                            ? Text(_budgetError!)
                            : const LinearProgressIndicator(),
                      ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Recent transaction',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => walletPush<void>(
                        context,
                        WalletTransactionsScreen(repository: _repo),
                      ),
                      child: const Text('View all'),
                    ),
                  ],
                ),
                if (_transactions.isEmpty)
                  const WalletPanel(
                    child: Text(
                      'No transactions yet',
                      textAlign: TextAlign.center,
                    ),
                  ),
                for (final transaction in _transactions.take(5))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: walletTransactionTile(transaction),
                  ),
                if (_error != null)
                  ErrorView(message: _error!, onRetry: _load, compact: true),
              ],
            ),
          ),
  );
  Widget _breakdown(String label, String amount, Color color) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Brand.onSurfaceVariant, fontSize: 11),
        ),
        const SizedBox(height: 6),
        FittedBox(
          child: Text(
            walletMoney(amount, _wallet!['currency'] as String),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 6),
        Container(width: 16, height: 2, color: color),
      ],
    ),
  );
}

class WalletSpendingPanel extends StatelessWidget {
  const WalletSpendingPanel({super.key, required this.budget});
  final WalletBudget budget;
  @override
  Widget build(BuildContext context) => WalletPanel(
    color: Brand.primary.withValues(alpha: 0.12),
    border: BorderSide(color: Brand.primary.withValues(alpha: 0.4)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Spending Limit',
                style: TextStyle(color: Brand.onSurfaceVariant, fontSize: 13),
              ),
            ),
            Flexible(
              child: Text(
                budget.limit == null
                    ? 'Not set'
                    : '${walletMoney(budget.limit!, budget.currency)}/Month',
                textAlign: TextAlign.end,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: budget.progress,
            color: Brand.primary,
            backgroundColor: Brand.surfaceContainerHigh,
            minHeight: 6,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Text(
                walletMoney(budget.spent, budget.currency),
                style: const TextStyle(
                  color: Brand.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
            ),
            Text(
              'Reset in ${budget.daysRemaining} days',
              style: const TextStyle(
                color: Brand.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

String _total(Iterable<HomeTransaction> rows) {
  var minor = 0;
  for (final row in rows) {
    final parts = row.amount.split('.');
    minor +=
        int.parse(parts.first) * 100 +
        int.parse((parts.length > 1 ? parts.last : '').padRight(2, '0'));
  }
  return '${minor ~/ 100}.${(minor % 100).toString().padLeft(2, '0')}';
}

class WalletTransactionsScreen extends StatefulWidget {
  const WalletTransactionsScreen({super.key, required this.repository});
  final WalletRepository repository;
  @override
  State<WalletTransactionsScreen> createState() =>
      _WalletTransactionsScreenState();
}

class _WalletTransactionsScreenState extends State<WalletTransactionsScreen> {
  List<HomeTransaction>? _items;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final items = await widget.repository.transactions();
      if (mounted) {
        setState(() {
          _items = items;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is ApiFailure
              ? e.message
              : 'Could not load transactions.',
        );
        walletError(e);
      }
    }
  }

  @override
  Widget build(BuildContext context) => BondeScaffold(
    title: 'Wallet Transactions',
    body: _error != null
        ? ErrorView(message: _error!, onRetry: _load)
        : _items == null
        ? const BondePageSkeleton()
        : RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                if (_items!.isEmpty)
                  const WalletPanel(
                    child: Text(
                      'No transactions yet',
                      textAlign: TextAlign.center,
                    ),
                  ),
                for (final item in _items!)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: walletTransactionTile(item),
                  ),
              ],
            ),
          ),
  );
}

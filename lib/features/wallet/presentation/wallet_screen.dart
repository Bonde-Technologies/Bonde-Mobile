import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/errors/api_failure.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/bonde_balance_card.dart';
import '../../../core/widgets/bonde_scaffold.dart';
import '../../../core/widgets/bonde_transaction_tile.dart';
import '../../../core/widgets/error_view.dart';
import '../../home/data/home_models.dart';
import '../data/wallet_repository.dart';
import 'wallet_flow_screens.dart';
import 'widgets/wallet_widgets.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key, this.repository});
  final WalletRepository? repository;
  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  late final _repo = widget.repository ?? walletRepository();
  Map<String, dynamic>? _wallet;
  List<HomeTransaction> _transactions = [];
  CardSpend? _spend;
  String? _error;
  bool _loading = false;
  @override
  void initState() {
    super.initState();
    walletRevision.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    walletRevision.removeListener(_load);
    super.dispose();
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
            final transactions = await _repo.transactions();
            if (mounted) setState(() => _transactions = transactions);
          } catch (e) {
            if (mounted) walletError(e);
          }
        }(),
        () async {
          try {
            final spend = await _repo.cardSpend(wallet['currency'] as String);
            if (mounted) setState(() => _spend = spend);
          } catch (e) {
            if (mounted) walletError(e);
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
              : const Center(child: CircularProgressIndicator())
        : RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.all(context.dsW(16)),
              children: [
                BondeBalanceCard(
                  label: 'Total Wallet Balance',
                  balance: walletMoney(
                    _wallet!['balance'] as String,
                    _wallet!['currency'] as String,
                  ),
                  showFooter: false,
                  gain: '',
                  tag: null,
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
                        WalletBudgetingScreen(
                          spend: _spend ?? CardSpend.none,
                          currency: _wallet!['currency'] as String,
                        ),
                      ),
                    ),
                    _action(
                      'Analytics',
                      'analytics',
                      () => walletPush<void>(
                        context,
                        WalletAnalyticsScreen(
                          transactions: _transactions,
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
                WalletSpendingPanel(
                  spend: _spend ?? CardSpend.none,
                  currency: _wallet!['currency'] as String,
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

Widget walletTransactionTile(
  HomeTransaction transaction,
) => BondeTransactionTile(
  title: transaction.title,
  subtitle: DateFormat('MMM d, h:mm a').format(transaction.createdAt.toLocal()),
  amount: walletMoney(transaction.amount, transaction.currency),
  isPositive: transaction.isPositive,
  leadingIcon: transaction.isPositive
      ? Icons.south_west_rounded
      : Icons.north_east_rounded,
  status: transaction.approvalStatus == HomeApprovalStatus.declined
      ? BondeTransactionStatus.declined
      : switch (transaction.status) {
          HomeTransactionStatus.success => BondeTransactionStatus.successful,
          HomeTransactionStatus.pending => BondeTransactionStatus.pending,
          HomeTransactionStatus.fail => BondeTransactionStatus.failed,
        },
);

class WalletSpendingPanel extends StatelessWidget {
  const WalletSpendingPanel({
    super.key,
    required this.spend,
    required this.currency,
  });
  final CardSpend spend;
  final String currency;
  @override
  Widget build(BuildContext context) => WalletPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Spending Limit',
                style: TextStyle(color: Brand.onSurfaceVariant),
              ),
            ),
            Flexible(
              child: Text(
                spend.hasLimit
                    ? '${walletMoney(spend.limit, currency)}/Month'
                    : 'No card limits set',
                textAlign: TextAlign.end,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: spend.progress,
            color: Brand.primary,
            backgroundColor: Brand.surfaceContainerHigh,
            minHeight: 6,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          '${walletMoney(spend.spent, currency)} total card spend',
          style: const TextStyle(color: Brand.onSurfaceVariant, fontSize: 12),
        ),
      ],
    ),
  );
}

class WalletBudgetingScreen extends StatelessWidget {
  const WalletBudgetingScreen({
    super.key,
    required this.spend,
    required this.currency,
  });
  final CardSpend spend;
  final String currency;
  @override
  Widget build(BuildContext context) => BondeScaffold(
    title: 'Budgeting',
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        WalletSpendingPanel(spend: spend, currency: currency),
        const SizedBox(height: 20),
        const Text(
          'Manage spending limits and budget rules on your cards.',
          style: TextStyle(color: Brand.onSurfaceVariant),
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: () => context.go(AppRoutes.cards),
          child: const Text('Manage card budgets'),
        ),
      ],
    ),
  );
}

class WalletAnalyticsScreen extends StatelessWidget {
  const WalletAnalyticsScreen({
    super.key,
    required this.transactions,
    required this.currency,
  });
  final List<HomeTransaction> transactions;
  final String currency;
  @override
  Widget build(BuildContext context) {
    final settled = transactions.where(
      (e) => e.currency == currency && e.isSettled,
    );
    return BondeScaffold(
      title: 'Analytics',
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Wallet activity',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Totals across your transaction history',
            style: TextStyle(color: Brand.onSurfaceVariant),
          ),
          const SizedBox(height: 20),
          for (final type in HomeTransactionType.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: WalletPanel(
                child: WalletDetailRow(
                  switch (type) {
                    HomeTransactionType.deposit => 'Deposits',
                    HomeTransactionType.withdrawal => 'Withdrawals',
                    HomeTransactionType.payment => 'Payments',
                    HomeTransactionType.transfer => 'Transfers',
                  },
                  walletMoney(
                    _total(settled.where((e) => e.type == type)),
                    currency,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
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
        ? const Center(child: CircularProgressIndicator())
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

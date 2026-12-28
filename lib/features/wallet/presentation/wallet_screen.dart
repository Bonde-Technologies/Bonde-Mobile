import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/errors/api_failure.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/services/profile_preferences.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/bonde_amount.dart';
import '../../../core/widgets/bonde_page_skeleton.dart';
import '../../home/data/home_models.dart';
import '../data/wallet_insights.dart';
import '../data/wallet_repository.dart';
import 'wallet_analytics_screen.dart';
import 'wallet_budget_screen.dart';
import 'wallet_flow_screens.dart';
import 'wallet_ownership.dart';
import 'widgets/wallet_transaction_tile.dart';
import 'widgets/wallet_widgets.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key, this.repository});
  final WalletRepository? repository;
  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen>
    with WidgetsBindingObserver, WalletOwnedState<WalletScreen> {
  late final _repo = widget.repository ?? walletRepository();
  Map<String, dynamic>? _wallet;
  List<HomeTransaction>? _transactions;
  WalletBudget? _budget;
  String? _error, _activityError, _budgetError;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    walletRevision.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    walletRevision.removeListener(_load);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        ModalRoute.of(context)?.isCurrent == true) {
      _load();
    }
  }

  Future<void> _load() async {
    if (!walletOwned) return;
    final request = beginWalletRead();
    try {
      final wallet = await _repo.wallet();
      if (!walletReadCurrent(request)) return;
      if (wallet['balance'] is! String ||
          wallet['currency'] is! String ||
          !RegExp(
            r'^\d{1,12}(\.\d{1,2})?$',
          ).hasMatch(wallet['balance'] as String)) {
        throw const FormatException('Invalid wallet balance');
      }
      setState(() {
        _wallet = wallet;
        _error = null;
      });
      await Future.wait<void>([
        () async {
          try {
            final items = await _repo.transactions();
            if (walletReadCurrent(request)) {
              setState(() {
                _transactions = items;
                _activityError = null;
              });
            }
          } catch (_) {
            if (walletReadCurrent(request)) {
              setState(
                () =>
                    _activityError = 'Recent activity could not be refreshed.',
              );
            }
          }
        }(),
        () async {
          try {
            final budget = await _repo.budget();
            if (walletReadCurrent(request)) {
              setState(() {
                _budget = budget;
                _budgetError = null;
              });
            }
          } catch (_) {
            if (walletReadCurrent(request)) {
              setState(() => _budgetError = 'Monthly budget unavailable.');
            }
          }
        }(),
      ]);
    } catch (e) {
      if (walletReadCurrent(request)) {
        setState(
          () => _error = e is ApiFailure
              ? e.message
              : 'Could not load your wallet.',
        );
      }
    }
  }

  Future<void> _open(String route) async {
    await ownedWalletNavigate<Object?>(
      context,
      () => context.push<Object?>(route),
      onReturn: _load,
    );
  }

  Widget _action(String label, String asset, VoidCallback tap) => Semantics(
    button: true,
    label: label,
    child: InkWell(
      onTap: tap,
      borderRadius: BorderRadius.circular(16),
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
          child: Column(
            children: [
              Container(
                width: 52,
                height: 52,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF232225),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Image.asset('assets/icons/wallet/$asset.png'),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, height: 1.2),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  @override
  Widget build(BuildContext context) => WalletScaffold(
    showBack: false,
    body: _wallet == null
        ? (_error != null
              ? SingleChildScrollView(
                  child: WalletErrorView(message: _error!, onRetry: _load),
                )
              : const BondePageSkeleton())
        : RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 36, 16, 16),
              children: [
                ValueListenableBuilder<Map<String, dynamic>>(
                  valueListenable: ProfilePreferences.instance,
                  builder: (context, prefs, _) => Container(
                    padding: const EdgeInsets.all(20),
                    constraints: const BoxConstraints(minHeight: 108),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFF4B00), Color(0xFFCB3800)],
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'AVAILABLE WALLET BALANCE',
                          style: TextStyle(
                            fontSize: 11,
                            height: 1.2,
                            color: Colors.white70,
                          ),
                        ),
                        const SizedBox(height: 10),
                        BondeAmount(
                          prefs['hideBalances'] == true
                              ? '••••••'
                              : walletMoney(
                                  _wallet!['balance'] as String,
                                  _wallet!['currency'] as String,
                                ),
                          center: true,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 34,
                            height: 1.1,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                LayoutBuilder(
                  builder: (context, bounds) {
                    final actions = <Widget>[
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
                    ];
                    const labels = [
                      'Fund wallet',
                      'Withdraw',
                      'Budgeting',
                      'Analytics',
                    ];
                    final style = DefaultTextStyle.of(
                      context,
                    ).style.merge(const TextStyle(fontSize: 12, height: 1.2));
                    double wordWidth = 60;
                    for (final label in labels) {
                      for (final text in label.split(' ')) {
                        final painter = TextPainter(
                          text: TextSpan(text: text, style: style),
                          textDirection: Directionality.of(context),
                          textScaler: MediaQuery.textScalerOf(context),
                        )..layout();
                        final width = painter.width + 8;
                        if (width > wordWidth) wordWidth = width;
                        painter.dispose();
                      }
                    }
                    if (wordWidth * 4 <= bounds.maxWidth) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final action in actions) Expanded(child: action),
                        ],
                      );
                    }
                    final columns = wordWidth * 2 + 12 <= bounds.maxWidth
                        ? 2
                        : 1;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        for (final action in actions)
                          SizedBox(
                            width:
                                (bounds.maxWidth - 12 * (columns - 1)) /
                                columns,
                            child: action,
                          ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 20),
                ValueListenableBuilder<Map<String, dynamic>>(
                  valueListenable: ProfilePreferences.instance,
                  builder: (context, prefs, _) => WalletPanel(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: LayoutBuilder(
                      builder: (context, bounds) {
                        final fields = [
                          (
                            'Available',
                            _wallet!['balance'] as String,
                            Brand.success,
                          ),
                          (
                            'Pending in',
                            _transactions == null || _activityError != null
                                ? null
                                : _total(
                                    _transactions!.where(
                                      (e) =>
                                          e.type ==
                                              HomeTransactionType.deposit &&
                                          e.status ==
                                              HomeTransactionStatus.pending &&
                                          e.currency == _wallet!['currency'],
                                    ),
                                  ),
                            Brand.warning,
                          ),
                          (
                            'Pending out',
                            _transactions == null || _activityError != null
                                ? null
                                : _total(
                                    _transactions!.where(
                                      (e) =>
                                          e.type ==
                                              HomeTransactionType.withdrawal &&
                                          e.status ==
                                              HomeTransactionStatus.pending &&
                                          e.currency == _wallet!['currency'],
                                    ),
                                  ),
                            Brand.info,
                          ),
                        ];
                        final stacked =
                            MediaQuery.textScalerOf(context).scale(1) > 1.3;
                        return Wrap(
                          spacing: 12,
                          runSpacing: 16,
                          children: [
                            for (final field in fields)
                              SizedBox(
                                width: stacked
                                    ? bounds.maxWidth
                                    : (bounds.maxWidth - 24) / 3,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      field.$1,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        height: 1.0,
                                        color: Brand.onSurfaceVariant,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      prefs['hideBalances'] == true
                                          ? '••••'
                                          : field.$2 == null
                                          ? 'Unavailable'
                                          : walletMoney(
                                              field.$2!,
                                              _wallet!['currency'] as String,
                                            ),
                                      style: const TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 14,
                                        height: 1.1,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Container(
                                      width: 18,
                                      height: 2,
                                      color: field.$3,
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (_budget != null)
                  WalletSpendingPanel(budget: _budget!)
                else
                  WalletPanel(
                    child: Text(_budgetError ?? 'Loading monthly budget…'),
                  ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Recent transaction',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => _open(AppRoutes.transactions),
                      child: const Text('View all'),
                    ),
                  ],
                ),
                if (_activityError != null)
                  WalletPanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_activityError!),
                        TextButton(
                          onPressed: _load,
                          child: const Text('Retry activity'),
                        ),
                      ],
                    ),
                  ),
                if (_transactions == null && _activityError == null)
                  const WalletPanel(child: Text('Loading activity…')),
                if (_transactions?.isEmpty == true && _activityError == null)
                  const WalletPanel(
                    child: Text(
                      'No transactions yet',
                      textAlign: TextAlign.center,
                    ),
                  ),
                for (final item
                    in (_transactions ?? const <HomeTransaction>[]).take(5))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: walletTransactionTile(item),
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

class WalletSpendingPanel extends StatelessWidget {
  const WalletSpendingPanel({super.key, required this.budget});
  final WalletBudget budget;
  @override
  Widget build(BuildContext context) => WalletPanel(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
    color: Brand.primary.withValues(alpha: 0.10),
    border: BorderSide(color: Brand.primary.withValues(alpha: 0.24)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Monthly budget',
                style: TextStyle(
                  color: Brand.onSurfaceVariant,
                  fontSize: 13,
                  height: 1.2,
                ),
              ),
            ),
            Flexible(
              child: Text(
                budget.limit == null
                    ? 'Not set'
                    : '${walletMoney(budget.limit!, budget.currency)}/Month',
                textAlign: TextAlign.end,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: budget.progress,
            color: Brand.primary,
            backgroundColor: Brand.surfaceContainerHigh,
            minHeight: 5,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 12,
          runSpacing: 8,
          children: [
            Text(
              walletMoney(budget.spent, budget.currency),
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: Brand.onSurfaceVariant,
              ),
            ),
            Text(
              'Reset in ${budget.daysRemaining} days',
              style: const TextStyle(
                fontSize: 12,
                color: Brand.onSurfaceVariant,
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
  const WalletTransactionsScreen({
    super.key,
    required this.repository,
    this.window,
    this.currency,
  });
  final AnalyticsWindow? window;
  final String? currency;
  final WalletRepository repository;
  @override
  State<WalletTransactionsScreen> createState() =>
      _WalletTransactionsScreenState();
}

class _WalletTransactionsScreenState extends State<WalletTransactionsScreen>
    with WalletOwnedState<WalletTransactionsScreen> {
  List<HomeTransaction>? _items;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final request = beginWalletRead();

    try {
      final items = await widget.repository.transactions();
      if (walletReadCurrent(request)) {
        setState(() {
          _items = items
              .where(
                (item) =>
                    (widget.currency == null ||
                        item.currency == widget.currency) &&
                    (widget.window == null ||
                        widget.window!.contains(item.createdAt.toLocal())),
              )
              .toList();
          _error = null;
        });
      }
    } catch (e) {
      if (walletReadCurrent(request)) {
        setState(
          () => _error = e is ApiFailure
              ? e.message
              : 'Could not load transactions.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => WalletScaffold(
    title: 'Transactions',
    body: _error != null
        ? WalletErrorView(message: _error!, onRetry: _load)
        : _items == null
        ? const BondePageSkeleton()
        : RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                if (widget.window != null) ...[
                  Text(
                    '${widget.currency ?? ''} · ${DateFormat.yMMMd().format(widget.window!.start)} – ${DateFormat.yMMMd().format(widget.window!.end.subtract(const Duration(days: 1)))}',
                    style: const TextStyle(color: Brand.onSurfaceVariant),
                  ),
                  const SizedBox(height: 16),
                ],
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

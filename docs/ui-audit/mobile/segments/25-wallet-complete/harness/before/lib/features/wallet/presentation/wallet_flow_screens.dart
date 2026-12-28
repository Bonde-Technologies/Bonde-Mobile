import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/money_formatter.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:bonde/core/widgets/bonde_page_skeleton.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'package:bonde/core/widgets/bonde_snackbar.dart';
import 'package:bonde/core/widgets/bonde_text_field.dart';
import 'package:bonde/core/widgets/error_view.dart';
import 'package:bonde/features/finance/finance_confirmation.dart';
import 'package:bonde/features/finance/finance_handoff_owner.dart';
import 'package:bonde/features/finance/finance_setup_screen.dart';
import '../data/deposit_quote.dart';
import '../data/wallet_repository.dart';
import 'widgets/wallet_widgets.dart';

WalletRepository walletRepository() => WalletRepository(getIt<ApiClient>());
void walletError(Object error) => getIt<UiFeedbackService>().showSnackBar(
  error is ApiFailure
      ? error.message
      : 'Something went wrong. Please try again.',
  type: FeedbackType.error,
);
String walletMoney(String amount, String currency) =>
    MoneyFormatter.format(amount, prefix: MoneyFormatter.prefixFor(currency));
Future<T?> walletPush<T>(BuildContext context, Widget screen) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => screen));

class FundWalletScreen extends StatefulWidget {
  const FundWalletScreen({super.key, this.repository});
  final WalletRepository? repository;
  @override
  State<FundWalletScreen> createState() => _FundWalletScreenState();
}

class _FundWalletScreenState extends State<FundWalletScreen> {
  late final _repo = widget.repository ?? walletRepository();
  String? _currency;
  String? _error;
  bool _busy = false;
  FinanceHandoffOwner? _bankingIntent;
  @override
  void dispose() {
    _bankingIntent?.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final wallet = await _repo.wallet();
      if (mounted) {
        setState(() {
          _currency = wallet['currency'] as String;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is ApiFailure ? e.message : 'Could not load wallet.',
        );
        walletError(e);
      }
    }
  }

  Future<void> _continue(String amount) async {
    if (_busy) return;
    _bankingIntent?.dispose();
    final owner = _bankingIntent = FinanceHandoffOwner(
      context,
      onRetired: () {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            setState(() {
              _busy = false;
              _error =
                  'Funding setup paused. Reload your wallet before trying again.';
            });
          }
        });
        WidgetsBinding.instance.scheduleFrame();
      },
    );
    if (!owner.active) {
      owner.dispose();
      return;
    }
    setState(() => _busy = true);
    try {
      if (!await ensureFinanceReady(context, bankingOnly: true, owner: owner)) {
        return;
      }
      owner.check();
      final quote = await _repo.depositQuote(amount);
      owner.check();
      final account = await _repo.depositAccount();
      if (!mounted || !owner.active) return;
      if (account['currency'] != _currency) {
        throw const ApiFailure(
          kind: FailureKind.business,
          message: 'The funding account currency does not match your wallet.',
        );
      }
      await walletPush<void>(
        context,
        FundingDetailsScreen(account: account, quote: quote),
      );
    } catch (e) {
      if (mounted && owner.active) walletError(e);
    } finally {
      owner.dispose();
      if (mounted && identical(_bankingIntent, owner)) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => BondeScaffold(
    title: 'Fund Wallet',
    body: _error != null
        ? ErrorView(message: _error!, onRetry: _load)
        : _currency == null
        ? const BondePageSkeleton()
        : WalletAmountEntry(
            currency: _currency!,
            label: 'Amount to receive in your wallet',
            header: const Padding(
              padding: EdgeInsets.only(bottom: 16),
              child: Text(
                'You pay a 2% Bonde deposit fee, Flutterwave’s 2% fee and 7.5% VAT on the Flutterwave fee. We’ll show the total amount to send before you transfer.',
              ),
            ),
            busy: _busy,
            onContinue: _continue,
          ),
  );
}

class FundingDetailsScreen extends StatelessWidget {
  const FundingDetailsScreen({
    super.key,
    required this.account,
    required this.quote,
  });
  final Map<String, dynamic> account;
  final DepositQuote quote;
  Future<void> _done(BuildContext context) async {
    walletRevision.value++;
    await showWalletSheet<void>(
      context,
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'assets/icons/wallet/transaction_in_progress.png',
            width: BondeMetrics.sheetIconSize(context),
            height: BondeMetrics.sheetIconSize(context),
          ),
          const SizedBox(height: 16),
          const Text(
            'Awaiting your transfer',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'We’ll notify you once your funds have been received and added to your wallet.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Brand.onSurfaceVariant),
          ),
          const SizedBox(height: 20),
          const Divider(),
          WalletDetailRow('Bank', account['bankName'] as String),
          WalletDetailRow(
            'Total to send',
            walletMoney(quote.totalToSend, 'NGN'),
          ),
          const SizedBox(height: 20),
          BondeButton.primary(
            label: 'Back to wallet',
            onPressed: () {
              Navigator.pop(context);
              context.go(AppRoutes.wallet);
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => BondeScaffold(
    title: 'Funding Details',
    actions: [
      IconButton(
        tooltip: 'Funding status',
        onPressed: () => _done(context),
        icon: const Icon(Icons.menu_rounded),
      ),
    ],
    body: LayoutBuilder(
      builder: (context, bounds) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: bounds.maxHeight),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  children: [
                    WalletPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            account['bankName'] as String,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Divider(height: 32),
                          WalletDetailRow(
                            'Total to send',
                            walletMoney(quote.totalToSend, 'NGN'),
                            copy: true,
                          ),
                          const Divider(),
                          WalletDetailRow(
                            'Wallet credit',
                            walletMoney(quote.walletCredit, 'NGN'),
                          ),
                          WalletDetailRow(
                            'Bonde deposit fee (2%)',
                            walletMoney(quote.bondeFee, 'NGN'),
                          ),
                          WalletDetailRow(
                            'Flutterwave fee (2%)',
                            walletMoney(quote.flutterwaveFee, 'NGN'),
                          ),
                          WalletDetailRow(
                            'VAT on Flutterwave fee (7.5%)',
                            walletMoney(quote.vat, 'NGN'),
                          ),
                          const Divider(),
                          WalletDetailRow(
                            'Account number',
                            account['accountNumber'] as String,
                            copy: true,
                          ),
                          WalletDetailRow(
                            'Account name',
                            account['accountName'] as String? ?? 'Unavailable',
                          ),
                          if (account['expiresAt'] != null)
                            WalletDetailRow(
                              'Expires',
                              DateTime.tryParse(
                                    account['expiresAt'] as String,
                                  )?.toLocal().toString() ??
                                  account['expiresAt'] as String,
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Send the total shown above to this permanent account. Fees are deducted before your wallet is credited. Final fees and wallet credit are reconciled from the verified transfer; a different amount sent will change your wallet credit.',
                      style: TextStyle(color: Brand.onSurfaceVariant),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 32),
                  child: BondeButton.primary(
                    label: 'Done',
                    onPressed: () => _done(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class WithdrawScreen extends StatefulWidget {
  const WithdrawScreen({super.key, this.repository});
  final WalletRepository? repository;
  @override
  State<WithdrawScreen> createState() => _WithdrawScreenState();
}

class _WithdrawScreenState extends State<WithdrawScreen> {
  late final _repo = widget.repository ?? walletRepository();
  Map<String, dynamic>? _wallet;
  List<WithdrawalAccount> _accounts = [];
  String? _error;
  String? _removingId;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final wallet = await _repo.wallet();
      final accounts = await _repo.savedAccounts();
      if (mounted) {
        setState(() {
          _wallet = wallet;
          _accounts = accounts;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is ApiFailure ? e.message : 'Could not load wallet.',
        );
        walletError(e);
      }
    }
  }

  Future<void> _open(WithdrawalAccount account) async {
    await walletPush<void>(
      context,
      WithdrawAmountScreen(
        repository: _repo,
        wallet: _wallet!,
        account: account,
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _add() async {
    final account = await walletPush<WithdrawalAccount>(
      context,
      AddBankDetailsScreen(repository: _repo),
    );
    if (account != null && mounted) await _open(account);
    if (mounted) await _load();
  }

  Future<void> _remove(WithdrawalAccount account) async {
    if (_removingId != null || account.id == null) return;
    setState(() => _removingId = account.id);
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Remove bank account?'),
          content: Text(
            '${account.bank.name} •${account.number.substring(account.number.length - 4)}\nYou can add it again later.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Remove'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
      await _repo.removeSavedAccount(account.id!);
      if (!mounted) return;
      await _load();
      if (mounted) {
        getIt<UiFeedbackService>().showSnackBar(
          'Bank account removed',
          type: FeedbackType.success,
        );
      }
    } catch (error) {
      if (mounted) walletError(error);
    } finally {
      if (mounted) setState(() => _removingId = null);
    }
  }

  @override
  Widget build(BuildContext context) => BondeScaffold(
    title: 'Withdraw',
    body: _error != null
        ? ErrorView(message: _error!, onRetry: _load)
        : _wallet == null
        ? const BondePageSkeleton()
        : ListView(
            padding: const EdgeInsets.all(16),
            children: [
              WalletPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Available Balance',
                      style: TextStyle(color: Brand.onSurfaceVariant),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      walletMoney(
                        _wallet!['balance'] as String,
                        _wallet!['currency'] as String,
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
              const Text(
                'Select bank account',
                style: TextStyle(color: Brand.onSurfaceVariant),
              ),
              const SizedBox(height: 12),
              for (final account in _accounts)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: WalletPanel(
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.account_balance_outlined),
                      title: Text(account.bank.name),
                      subtitle: Text(
                        '•••• ${account.number.substring(account.number.length - 4)}\n${account.name}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (account.id != null)
                            IconButton(
                              tooltip:
                                  'Remove ${account.bank.name} account ending ${account.number.substring(account.number.length - 4)}',
                              onPressed: _removingId == null
                                  ? () => _remove(account)
                                  : null,
                              icon: const Icon(Icons.delete_outline),
                            ),
                          const Icon(Icons.chevron_right),
                        ],
                      ),
                      onTap: _removingId == null ? () => _open(account) : null,
                    ),
                  ),
                ),
              WalletPanel(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.account_balance_outlined),
                  title: const Text('Add new bank account'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _add,
                ),
              ),
            ],
          ),
  );
}

class AddBankDetailsScreen extends StatefulWidget {
  const AddBankDetailsScreen({super.key, required this.repository});
  final WalletRepository repository;
  @override
  State<AddBankDetailsScreen> createState() => _AddBankDetailsScreenState();
}

class _AddBankDetailsScreenState extends State<AddBankDetailsScreen> {
  final _number = TextEditingController();
  WalletBank? _bank;
  WithdrawalAccount? _account;
  bool _save = true;
  bool _busy = false;
  int _revision = 0;
  @override
  void dispose() {
    _number.dispose();
    super.dispose();
  }

  Future<void> _resolve() async {
    final revision = ++_revision;
    setState(() => _account = null);
    if (_bank == null || _number.text.length != 10) return;
    setState(() => _busy = true);
    try {
      final account = await widget.repository.resolve(_bank!, _number.text);
      if (mounted && revision == _revision) setState(() => _account = account);
    } catch (e) {
      if (mounted && revision == _revision) walletError(e);
    } finally {
      if (mounted && revision == _revision) setState(() => _busy = false);
    }
  }

  Future<void> _selectBank() async {
    final bank = await walletPush<WalletBank>(
      context,
      SelectBankScreen(repository: widget.repository),
    );
    if (!mounted || bank == null) return;
    setState(() => _bank = bank);
    await _resolve();
  }

  Future<void> _continue() async {
    var account = _account;
    if (account == null || _busy) return;
    setState(() => _busy = true);
    try {
      if (_save) account = await widget.repository.saveAccount(account);
      if (mounted) Navigator.pop(context, account);
    } catch (e) {
      if (mounted) walletError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => BondeScaffold(
    title: 'Add Bank Details',
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Select Bank',
          style: TextStyle(color: Brand.onSurfaceVariant),
        ),
        const SizedBox(height: 8),
        WalletPanel(
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(_bank?.name ?? 'Choose bank'),
            trailing: const Icon(Icons.keyboard_arrow_down),
            onTap: _busy ? null : _selectBank,
          ),
        ),
        const SizedBox(height: 20),
        BondeTextField(
          controller: _number,
          label: 'Account Number',
          hint: 'Enter 10-digit account number',
          keyboardType: TextInputType.number,
          enabled: !_busy,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(10),
          ],
          onChanged: (_) => _resolve(),
        ),
        if (_busy)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          ),
        if (_account != null) ...[
          const SizedBox(height: 12),
          Text(
            _account!.name,
            style: const TextStyle(
              color: Brand.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Save account for further withdrawals'),
            value: _save,
            onChanged: _busy
                ? null
                : (value) => setState(() => _save = value ?? false),
            controlAffinity: ListTileControlAffinity.leading,
          ),
        ],
        const SizedBox(height: 32),
        BondeButton.primary(
          label: 'Continue',
          isLoading: _busy,
          onPressed: _account == null ? null : _continue,
        ),
      ],
    ),
  );
}

class SelectBankScreen extends StatefulWidget {
  const SelectBankScreen({super.key, required this.repository});
  final WalletRepository repository;
  @override
  State<SelectBankScreen> createState() => _SelectBankScreenState();
}

class _SelectBankScreenState extends State<SelectBankScreen> {
  final _search = TextEditingController();
  List<WalletBank>? _banks;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final banks = await widget.repository.banks();
      banks.sort((a, b) => a.name.compareTo(b.name));
      if (mounted) {
        setState(() {
          _banks = banks;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is ApiFailure ? e.message : 'Could not load banks.',
        );
        walletError(e);
      }
    }
  }

  @override
  Widget build(BuildContext context) => BondeScaffold(
    title: 'Select Bank',
    body: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          BondeTextField(
            controller: _search,
            hint: 'Search bank',
            prefixIcon: Icons.search,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: _error != null
                ? ErrorView(message: _error!, onRetry: _load)
                : _banks == null
                ? const BondePageSkeleton()
                : ListView(
                    children: [
                      for (final bank in _banks!.where(
                        (e) => e.name.toLowerCase().contains(
                          _search.text.toLowerCase(),
                        ),
                      ))
                        ListTile(
                          leading: const Icon(Icons.account_balance_outlined),
                          title: Text(bank.name),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.pop(context, bank),
                        ),
                      if (!_banks!.any(
                        (e) => e.name.toLowerCase().contains(
                          _search.text.toLowerCase(),
                        ),
                      ))
                        const Center(child: Text('No banks found')),
                    ],
                  ),
          ),
        ],
      ),
    ),
  );
}

class WithdrawAmountScreen extends StatefulWidget {
  const WithdrawAmountScreen({
    super.key,
    required this.repository,
    required this.wallet,
    required this.account,
  });
  final WalletRepository repository;
  final Map<String, dynamic> wallet;
  final WithdrawalAccount account;
  @override
  State<WithdrawAmountScreen> createState() => _WithdrawAmountScreenState();
}

class _WithdrawAmountScreenState extends State<WithdrawAmountScreen> {
  bool _busy = false;
  final _description = TextEditingController();
  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  Future<void> _confirm(String amount) async {
    if (_busy) return;
    if (_minor(amount) > _minor(widget.wallet['balance'] as String)) {
      getIt<UiFeedbackService>().showSnackBar(
        'Amount exceeds your available balance.',
        type: FeedbackType.error,
      );
      return;
    }
    late final String fee;
    try {
      fee = await widget.repository.withdrawalFee(amount: amount);
    } catch (error) {
      if (mounted) walletError(error);
      return;
    }
    if (!mounted) return;
    if (_minor(amount) + _minor(fee) >
        _minor(widget.wallet['balance'] as String)) {
      getIt<UiFeedbackService>().showSnackBar(
        'Amount and the $fee ${widget.wallet['currency']} fee exceed your available balance.',
        type: FeedbackType.error,
      );
      return;
    }
    final approved = await showWalletSheet<bool>(
      context,
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Confirm Withdrawal',
            style: TextStyle(
              color: Brand.primary,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            walletMoney(amount, widget.wallet['currency'] as String),
            style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
          ),
          const Divider(height: 32),
          WalletDetailRow(
            'Fee',
            walletMoney(fee, widget.wallet['currency'] as String),
          ),
          WalletDetailRow('Bank', widget.account.bank.name),
          WalletDetailRow('Account number', widget.account.number),
          WalletDetailRow('Account name', widget.account.name),
          BondeTextField(
            controller: _description,
            label: 'Description (optional)',
            inputFormatters: [LengthLimitingTextInputFormatter(255)],
          ),
          const SizedBox(height: 24),
          BondeButton.primary(
            label: 'Confirm withdrawal',
            onPressed: () => Navigator.pop(context, true),
          ),
          const SizedBox(height: 12),
          const Text(
            'Requires your transaction passcode',
            style: TextStyle(color: Brand.onSurfaceVariant, fontSize: 12),
          ),
        ],
      ),
    );
    if (!mounted || approved != true) return;
    final passcode = await confirmFinance(context);
    if (!mounted || passcode == null) return;
    setState(() => _busy = true);
    try {
      final result = await widget.repository.withdraw(
        account: widget.account,
        passcode: passcode,
        fee: fee,
        amount: amount,
        currency: widget.wallet['currency'] as String,
        narration: _description.text.trim(),
      );
      if (!mounted) return;
      setState(() => _busy = false);
      final success = result['status'] == 'SUCCEEDED';
      final failed = ['FAILED', 'REVERSED'].contains(result['status']);
      await showWalletSheet<void>(
        context,
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              success
                  ? 'assets/icons/wallet/withdrawal_successful.png'
                  : 'assets/icons/wallet/transaction_in_progress.png',
              width: BondeMetrics.sheetIconSize(context),
              height: BondeMetrics.sheetIconSize(context),
            ),
            const SizedBox(height: 16),
            Text(
              success
                  ? 'Withdrawal Successful'
                  : failed
                  ? 'Withdrawal Failed'
                  : 'Withdrawal in progress',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              success
                  ? 'Your funds have been sent to your selected account.'
                  : failed
                  ? 'Your withdrawal could not be completed.'
                  : 'We’ll notify you once your withdrawal has been completed.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Brand.onSurfaceVariant),
            ),
            const Divider(height: 32),
            WalletDetailRow('Bank', widget.account.bank.name),
            WalletDetailRow(
              'Amount',
              walletMoney(
                result['amount'] as String,
                result['currency'] as String,
              ),
            ),
            WalletDetailRow(
              'Transaction ID',
              result['id'] as String,
              copy: true,
            ),
            const SizedBox(height: 24),
            BondeButton.primary(
              label: 'Done',
              onPressed: () {
                Navigator.pop(context);
                context.go(AppRoutes.wallet);
              },
            ),
            BondeButton.text(
              label: 'View Receipt',
              onPressed: () {
                Navigator.pop(context);
                walletPush<void>(
                  context,
                  WalletReceiptScreen(result: result, account: widget.account),
                );
              },
            ),
          ],
        ),
      );
      if (mounted) {
        final wallet = await widget.repository.wallet();
        widget.wallet.addAll(wallet);
      }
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
      title: 'Withdraw',
      body: WalletAmountEntry(
        currency: widget.wallet['currency'] as String,
        busy: _busy,
        onContinue: _confirm,
      ),
    ),
  );
}

int _minor(String amount) {
  final parts = amount.split('.');
  return int.parse(parts.first) * 100 +
      int.parse((parts.length > 1 ? parts[1] : '').padRight(2, '0'));
}

class WalletReceiptScreen extends StatelessWidget {
  const WalletReceiptScreen({
    super.key,
    required this.result,
    required this.account,
  });
  final Map<String, dynamic> result;
  final WithdrawalAccount account;
  @override
  Widget build(BuildContext context) => BondeScaffold(
    title: 'Withdrawal Receipt',
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        WalletPanel(
          child: Column(
            children: [
              WalletDetailRow('Bank', account.bank.name),
              WalletDetailRow('Account number', account.number),
              WalletDetailRow('Account name', account.name),
              WalletDetailRow(
                'Amount',
                walletMoney(
                  result['amount'] as String,
                  result['currency'] as String,
                ),
              ),
              WalletDetailRow('Status', result['status'] as String),
              WalletDetailRow(
                'Transaction ID',
                result['id'] as String,
                copy: true,
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

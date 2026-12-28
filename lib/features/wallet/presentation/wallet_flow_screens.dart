import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:vector_graphics/vector_graphics.dart';

import '../../../core/di/di.dart';
import '../../../core/errors/api_failure.dart';
import '../../../core/network/api_client.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/services/ui_feedback_service.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/date_helpers.dart';
import '../../../core/utils/money_formatter.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/bonde_amount.dart';
import '../../../core/widgets/bonde_button.dart';
import '../../../core/widgets/bonde_page_skeleton.dart';
import '../../../core/widgets/bonde_snackbar.dart';
import '../../../core/widgets/bonde_text_field.dart';
import '../../approvals/presentation/approval_action_owner.dart';
import '../../finance/finance_handoff_owner.dart';
import '../../finance/finance_setup_screen.dart';
import '../../transactions/presentation/transaction_receipt_screen.dart'
    show ReceiptJaggedClipper;
import '../../transactions/presentation/transaction_style.dart';
import '../data/deposit_quote.dart';
import '../data/wallet_repository.dart';
import 'wallet_ownership.dart';
import 'widgets/wallet_widgets.dart';

WalletRepository walletRepository() => WalletRepository(getIt<ApiClient>());
void walletError(Object error) => getIt<UiFeedbackService>().showSnackBar(
  error is ApiFailure
      ? error.message
      : 'Something went wrong. Please try again.',
  type: FeedbackType.error,
);
String walletMoney(String amount, String currency) => MoneyFormatter.format(
  amount,
  prefix: currency == 'USD' ? r'$' : MoneyFormatter.prefixFor(currency),
);
Future<T?> walletPush<T>(BuildContext context, Widget screen) =>
    ownedWalletPush<T>(context, screen);

class FundWalletScreen extends StatefulWidget {
  const FundWalletScreen({super.key, this.repository});
  final WalletRepository? repository;
  @override
  State<FundWalletScreen> createState() => _FundWalletScreenState();
}

class _FundWalletScreenState extends State<FundWalletScreen>
    with WalletOwnedState<FundWalletScreen> {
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
    final request = beginWalletRead();

    try {
      final wallet = await _repo.wallet();
      if (walletReadCurrent(request)) {
        setState(() {
          _currency = wallet['currency'] as String;
          _error = null;
        });
      }
    } catch (e) {
      if (walletReadCurrent(request)) {
        setState(
          () => _error = e is ApiFailure ? e.message : 'Could not load wallet.',
        );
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
          if (walletOwned) {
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
      if (account['accountNumber'] is! String ||
          !RegExp(r'^\d{10}$').hasMatch(account['accountNumber'] as String) ||
          account['bankName'] is! String) {
        throw const ApiFailure(
          kind: FailureKind.server,
          message:
              'The funding bank details are incomplete. Reload before transferring.',
        );
      }
      if (account['expiresAt'] is String) {
        final expiry = DateTime.tryParse(account['expiresAt'] as String);
        if (expiry == null || !expiry.isAfter(DateTime.now())) {
          throw const ApiFailure(
            kind: FailureKind.business,
            message:
                'These funding details have expired. Reload before transferring.',
          );
        }
      }
      await owner.navigate(
        () => walletPush<void>(
          context,
          FundingDetailsScreen(account: account, quote: quote),
        ),
      );
    } catch (e) {
      if (walletOwned && owner.active) walletError(e);
    } finally {
      owner.dispose();
      if (walletOwned && identical(_bankingIntent, owner)) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => WalletScaffold(
    title: 'Fund Wallet',
    body: _error != null
        ? WalletErrorView(message: _error!, onRetry: _load)
        : _currency == null
        ? const BondePageSkeleton()
        : _currency != 'NGN'
        ? const SingleChildScrollView(
            child: WalletErrorView(
              message: 'Bank transfer funding currently supports NGN only.',
            ),
          )
        : WalletAmountEntry(
            currency: _currency!,
            label: 'Amount',
            header: const Padding(
              padding: EdgeInsets.only(bottom: 16),
              child: Text(
                'Enter the amount to receive. Review all deposit fees before making a transfer.',
              ),
            ),
            busy: _busy,
            onContinue: _continue,
          ),
  );
}

class FundingDetailsScreen extends StatefulWidget {
  const FundingDetailsScreen({
    super.key,
    required this.account,
    required this.quote,
  });
  final Map<String, dynamic> account;
  final DepositQuote quote;
  @override
  State<FundingDetailsScreen> createState() => _FundingDetailsScreenState();
}

class _FundingDetailsScreenState extends State<FundingDetailsScreen>
    with WalletOwnedState<FundingDetailsScreen> {
  bool _showing = false;
  ApprovalActionOwner? _intent;
  @override
  void dispose() {
    _intent?.dispose();
    super.dispose();
  }

  Future<void> _done() async {
    if (_showing || !walletOwned) return;
    final owner = _intent = ApprovalActionOwner(context);
    if (!owner.active) {
      owner.dispose();
      return;
    }
    setState(() => _showing = true);
    try {
      final back = await owner.navigate(
        () => showWalletActionSheet<bool>(
          context,
          (close) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/icons/wallet/transaction_in_progress.png',
                width: BondeMetrics.sheetIconSize(context),
                height: BondeMetrics.sheetIconSize(context),
              ),
              const SizedBox(height: 20),
              const Text(
                'Awaiting transfer confirmation',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              const Text(
                'Acknowledging a transfer does not confirm receipt. Your wallet is credited only after the bank transfer has been verified.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: Brand.onSurfaceVariant,
                  height: 1.5,
                ),
              ),
              const Divider(height: 40),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Transfer details',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
              WalletDetailRow('Bank', widget.account['bankName'] as String),
              WalletDetailRow(
                'Total to send',
                walletMoney(widget.quote.totalToSend, 'NGN'),
              ),
              const SizedBox(height: 20),
              BondeButton.primary(
                label: 'Back to wallet',
                borderRadius: 28,
                onPressed: () => close(true),
              ),
            ],
          ),
        ),
      );
      if (!mounted || !owner.active) return;
      walletRevision.value++;
      if (back == true) context.go(AppRoutes.wallet);
    } finally {
      owner.dispose();
      if (identical(_intent, owner)) _intent = null;
      if (walletOwned) setState(() => _showing = false);
    }
  }

  @override
  Widget build(BuildContext context) => WalletScaffold(
    title: 'Review Funding',
    body: LayoutBuilder(
      builder: (context, bounds) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: bounds.maxHeight),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    WalletPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.account_balance_outlined,
                                size: 24,
                                color: Brand.primary,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  widget.account['bankName'] as String,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 32),
                          WalletFundingField(
                            'Total to send',
                            walletMoney(widget.quote.totalToSend, 'NGN'),
                            copyValue: widget.quote.totalToSend,
                          ),
                          const Divider(height: 24),
                          WalletFundingField(
                            'Account number',
                            widget.account['accountNumber'] as String,
                            copyValue:
                                widget.account['accountNumber'] as String,
                          ),
                          const Divider(height: 24),
                          WalletFundingField(
                            'Account name',
                            widget.account['accountName'] as String? ??
                                'Unavailable',
                          ),
                          if (widget.account['expiresAt'] is String)
                            WalletFundingField(
                              'Expires',
                              DateTime.tryParse(
                                        widget.account['expiresAt'] as String,
                                      ) ==
                                      null
                                  ? 'Expiry unavailable'
                                  : DateHelpers.full(
                                      DateTime.parse(
                                        widget.account['expiresAt'] as String,
                                      ),
                                    ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    WalletPanel(
                      color: Brand.primary.withValues(alpha: .08),
                      border: BorderSide(
                        color: Brand.primary.withValues(alpha: .5),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Deposit fees',
                            style: TextStyle(
                              color: Brand.primary,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          WalletDetailRow(
                            'Wallet credit',
                            walletMoney(widget.quote.walletCredit, 'NGN'),
                          ),
                          WalletDetailRow(
                            'Bonde deposit fee (2%)',
                            walletMoney(widget.quote.bondeFee, 'NGN'),
                          ),
                          WalletDetailRow(
                            'Flutterwave fee (2%)',
                            walletMoney(widget.quote.flutterwaveFee, 'NGN'),
                          ),
                          WalletDetailRow(
                            'VAT on Flutterwave fee (7.5%)',
                            walletMoney(widget.quote.vat, 'NGN'),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Fees are deducted before crediting. The final credit is reconciled from the verified amount received.',
                            style: TextStyle(
                              color: Brand.onSurfaceVariant,
                              fontSize: 12,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 32),
                  child: BondeButton.primary(
                    label: 'I’ve made the transfer',
                    borderRadius: 28,
                    onPressed: _showing ? null : _done,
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

class WalletFundingField extends StatelessWidget {
  const WalletFundingField(this.label, this.value, {super.key, this.copyValue});
  final String label, value;
  final String? copyValue;
  Future<void> _copy(BuildContext context) async {
    final owner = ApprovalActionOwner(context);
    try {
      if (!context.mounted || !owner.active) return;
      await Clipboard.setData(ClipboardData(text: copyValue!));
      if (owner.active) {
        getIt<UiFeedbackService>().showSnackBar(
          '$label copied',
          type: FeedbackType.success,
        );
      }
    } finally {
      owner.dispose();
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: Brand.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                value,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        if (copyValue != null)
          IconButton(
            tooltip: 'Copy $label',
            onPressed: () => _copy(context),
            icon: const Icon(Icons.copy_outlined, size: 20),
          ),
      ],
    ),
  );
}

class WithdrawScreen extends StatefulWidget {
  const WithdrawScreen({super.key, this.repository});
  final WalletRepository? repository;
  @override
  State<WithdrawScreen> createState() => _WithdrawScreenState();
}

class _WithdrawScreenState extends State<WithdrawScreen>
    with WalletOwnedState<WithdrawScreen> {
  late final _repo = widget.repository ?? walletRepository();
  Map<String, dynamic>? _wallet;
  List<WithdrawalAccount> _accounts = [];
  String? _error;
  String? _removingId;
  bool _managing = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final request = beginWalletRead();

    try {
      final wallet = await _repo.wallet();
      final accounts = await _repo.savedAccounts();
      if (walletReadCurrent(request)) {
        setState(() {
          _wallet = wallet;
          _accounts = accounts;
          _error = null;
        });
      }
    } catch (e) {
      if (walletReadCurrent(request)) {
        setState(
          () => _error = e is ApiFailure ? e.message : 'Could not load wallet.',
        );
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
    if (walletOwned) await _load();
  }

  Future<void> _add() async {
    final account = await walletPush<WithdrawalAccount>(
      context,
      AddBankDetailsScreen(repository: _repo),
    );
    if (account != null && walletOwned) await _open(account);
    if (walletOwned) await _load();
  }

  Future<void> _remove(WithdrawalAccount account) async {
    if (_removingId != null || account.id == null || !walletOwned) return;
    final owner = ApprovalActionOwner(context);
    if (!owner.active) {
      owner.dispose();
      return;
    }
    setState(() => _removingId = account.id);
    try {
      final confirmed = await owner.navigate(
        () => showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Remove bank account?'),
            content: Text(
              '${account.bank.name} •${account.number.length > 4 ? account.number.substring(account.number.length - 4) : account.number}\nYou can add it again later.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Remove'),
              ),
            ],
          ),
        ),
      );
      if (!owner.active || confirmed != true) return;
      await withApprovalAction(
        owner,
        () => _repo.removeSavedAccount(account.id!),
      );
      if (!mounted || !owner.active) return;
      await _load();
      if (owner.active) {
        getIt<UiFeedbackService>().showSnackBar(
          'Bank account removed',
          type: FeedbackType.success,
        );
      }
    } catch (e) {
      if (owner.active) walletError(e);
    } finally {
      owner.dispose();
      if (walletOwned) setState(() => _removingId = null);
    }
  }

  @override
  Widget build(BuildContext context) => WalletScaffold(
    title: 'Withdraw',
    body: _error != null
        ? WalletErrorView(message: _error!, onRetry: _load)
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
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Select bank account',
                      style: TextStyle(
                        color: Brand.onSurfaceVariant,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  if (_accounts.isNotEmpty)
                    TextButton(
                      onPressed: () => setState(() => _managing = !_managing),
                      child: Text(_managing ? 'Done' : 'Manage'),
                    ),
                ],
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
                        '•••• ${account.number.length > 4 ? account.number.substring(account.number.length - 4) : account.number}\n${account.name}',
                      ),
                      trailing: _managing && account.id != null
                          ? IconButton(
                              tooltip: 'Remove ${account.bank.name} account',
                              onPressed: _removingId == null
                                  ? () => _remove(account)
                                  : null,
                              icon: const Icon(Icons.delete_outline),
                            )
                          : const Icon(Icons.chevron_right),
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

class _AddBankDetailsScreenState extends State<AddBankDetailsScreen>
    with WalletOwnedState<AddBankDetailsScreen> {
  final _number = TextEditingController();
  WalletBank? _bank;
  WithdrawalAccount? _account;
  bool _save = true, _busy = false, _saving = false;
  int _revision = 0;
  String? _fieldError;
  ApprovalActionOwner? _intent;
  @override
  void dispose() {
    _revision++;
    _intent?.dispose();
    _number.dispose();
    super.dispose();
  }

  Future<void> _resolve() async {
    final revision = ++_revision;
    final bank = _bank, number = _number.text;
    setState(() {
      _account = null;
      _fieldError = null;
      _busy = bank != null && number.length == 10;
    });
    if (bank == null || number.length != 10) return;
    try {
      final account = await widget.repository.resolve(bank, number);
      if (!walletOwned || revision != _revision) return;
      if (account.bank.code != bank.code ||
          account.number != number ||
          account.name.trim().isEmpty) {
        throw const FormatException('Bank account mismatch');
      }
      setState(() => _account = account);
    } catch (e) {
      if (walletOwned && revision == _revision) {
        setState(
          () => _fieldError = e is ApiFailure
              ? e.message
              : 'The bank details could not be verified. Check the bank and account number.',
        );
      }
    } finally {
      if (walletOwned && revision == _revision) setState(() => _busy = false);
    }
  }

  Future<void> _selectBank() async {
    if (_saving) return;
    final bank = await walletPush<WalletBank>(
      context,
      SelectBankScreen(repository: widget.repository),
    );
    if (!walletOwned || bank == null) return;
    setState(() => _bank = bank);
    await _resolve();
  }

  Future<void> _continue() async {
    var account = _account;
    if (account == null || _busy || _saving || !walletOwned) return;
    final owner = _intent = ApprovalActionOwner(context);
    if (!owner.active) {
      owner.dispose();
      return;
    }
    setState(() => _saving = true);
    try {
      if (_save) {
        account = await withApprovalAction(
          owner,
          () => widget.repository.saveAccount(account!),
        );
      }
      if (!mounted || !owner.active) return;
      if (account.number != _number.text ||
          account.bank.code != _bank?.code ||
          account.name.trim().isEmpty) {
        throw const FormatException('Saved account mismatch');
      }
      Navigator.pop(context, account);
    } catch (e) {
      if (walletOwned && owner.active) {
        setState(
          () => _fieldError = e is ApiFailure
              ? e.message
              : 'Unable to save these verified bank details. Try again.',
        );
      }
    } finally {
      owner.dispose();
      if (identical(_intent, owner)) _intent = null;
      if (walletOwned) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => WalletScaffold(
    title: 'Add Bank Details',
    body: LayoutBuilder(
      builder: (context, bounds) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: bounds.maxHeight),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Select Bank',
                      style: TextStyle(
                        color: Brand.onSurfaceVariant,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.all(16),
                        backgroundColor: const Color(0xFF1B1B1D),
                        minimumSize: const Size(44, 52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: _saving ? null : _selectBank,
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              _bank?.name ?? 'Choose bank',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.keyboard_arrow_down,
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Account Number',
                      style: TextStyle(
                        color: Brand.onSurfaceVariant,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _number,
                      enabled: !_saving,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(10),
                      ],
                      onChanged: (_) => _resolve(),
                      decoration: InputDecoration(
                        hintText: 'Enter 10-digit account number',
                        contentPadding: const EdgeInsets.all(16),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Color(0xFF353537),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Brand.primary),
                        ),
                      ),
                    ),
                    if (_busy)
                      const Padding(
                        padding: EdgeInsets.only(top: 12),
                        child: Text(
                          'Verifying account…',
                          style: TextStyle(color: Brand.onSurfaceVariant),
                        ),
                      ),
                    if (_fieldError != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            _fieldError!,
                            style: const TextStyle(
                              color: Brand.error,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    if (_account != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _account!.name,
                        style: const TextStyle(
                          color: Brand.primary,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Save account for further withdrawals',
                          style: TextStyle(fontSize: 13),
                        ),
                        value: _save,
                        onChanged: _saving
                            ? null
                            : (value) => setState(() => _save = value ?? false),
                        controlAffinity: ListTileControlAffinity.leading,
                      ),
                    ],
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 32),
                  child: BondeButton.primary(
                    label: _saving ? 'Saving account…' : 'Continue',
                    borderRadius: 28,
                    onPressed: _account == null || _busy || _saving
                        ? null
                        : _continue,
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

class SelectBankScreen extends StatefulWidget {
  const SelectBankScreen({super.key, required this.repository});
  final WalletRepository repository;
  @override
  State<SelectBankScreen> createState() => _SelectBankScreenState();
}

class _SelectBankScreenState extends State<SelectBankScreen>
    with WalletOwnedState<SelectBankScreen> {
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
    final request = beginWalletRead();

    try {
      final banks = await widget.repository.banks();
      banks.sort((a, b) => a.name.compareTo(b.name));
      if (walletReadCurrent(request)) {
        setState(() {
          _banks = banks;
          _error = null;
        });
      }
    } catch (e) {
      if (walletReadCurrent(request)) {
        setState(
          () => _error = e is ApiFailure ? e.message : 'Could not load banks.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => WalletScaffold(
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
                ? SingleChildScrollView(
                    child: WalletErrorView(message: _error!, onRetry: _load),
                  )
                : _banks == null
                ? const BondePageSkeleton()
                : ListView(
                    children: [
                      for (final bank in _banks!.where(
                        (e) => e.name.toLowerCase().contains(
                          _search.text.toLowerCase(),
                        ),
                      ))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: WalletPanel(
                            child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(
                                Icons.account_balance_outlined,
                              ),
                              title: Text(bank.name),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => Navigator.pop(context, bank),
                            ),
                          ),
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

class _WithdrawAmountScreenState extends State<WithdrawAmountScreen>
    with WalletOwnedState<WithdrawAmountScreen> {
  bool _busy = false;
  ApprovalActionOwner? _intent;
  @override
  void dispose() {
    _intent?.dispose();
    super.dispose();
  }

  Future<void> _confirm(String amount) async {
    if (_busy || !walletOwned) return;
    final owner = _intent = ApprovalActionOwner(context);
    if (!owner.active) {
      owner.dispose();
      return;
    }
    setState(() => _busy = true);
    try {
      final currency = widget.wallet['currency'] as String;
      if (currency != 'NGN') {
        throw const ApiFailure(
          kind: FailureKind.business,
          message: 'Bank withdrawals currently support NGN only.',
        );
      }
      if (!RegExp(r'^\d{10}$').hasMatch(widget.account.number) ||
          widget.account.bank.code.isEmpty ||
          widget.account.name.trim().isEmpty) {
        throw const ApiFailure(
          kind: FailureKind.business,
          message: 'Verify this bank account again before withdrawing.',
        );
      }
      if (_minor(amount) <= 0 ||
          _minor(amount) > _minor(widget.wallet['balance'] as String)) {
        throw const ApiFailure(
          kind: FailureKind.business,
          message: 'Amount exceeds your available balance.',
        );
      }
      final fee = await withApprovalAction(
        owner,
        () => widget.repository.withdrawalFee(amount: amount),
      );
      if (!mounted || !owner.active) return;
      if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(fee)) {
        throw const ApiFailure(
          kind: FailureKind.server,
          message: 'The withdrawal fee is unavailable. Try again.',
        );
      }
      if (_minor(amount) + _minor(fee) >
          _minor(widget.wallet['balance'] as String)) {
        throw ApiFailure(
          kind: FailureKind.business,
          message:
              'Amount and the $fee $currency fee exceed your available balance.',
        );
      }
      final approved = await owner.navigate(
        () => showWalletActionSheet<bool>(
          context,
          (close) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Confirm Withdrawal',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              Text(
                walletMoney(amount, currency),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 20),
              const Divider(),
              WalletDetailRow('Fee', walletMoney(fee, currency)),
              WalletDetailRow('Bank', widget.account.bank.name),
              WalletDetailRow('Account number', widget.account.number),
              WalletDetailRow('Account name', widget.account.name),
              const WalletDetailRow('Description', 'Bonde wallet withdrawal'),
              const SizedBox(height: 24),
              BondeButton.primary(
                label: 'Confirm withdrawal',
                borderRadius: 28,
                onPressed: () => close(true),
              ),
              const SizedBox(height: 12),
              const Text(
                'Requires your transaction passcode',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Brand.onSurfaceVariant),
              ),
            ],
          ),
        ),
      );
      if (!mounted || !owner.active || approved != true) return;
      final passcode = await confirmOwnedApprovalAction(
        context,
        owner,
        reason:
            'Withdraw ${walletMoney(amount, currency)} to ${widget.account.bank.name}, account ending ${widget.account.number.substring(6)}. Fee ${walletMoney(fee, currency)}.',
      );
      if (!owner.active || passcode == null) return;
      final result = await withApprovalAction(
        owner,
        () => widget.repository.withdraw(
          account: widget.account,
          amount: amount,
          currency: currency,
          passcode: passcode,
          fee: fee,
          narration: '',
        ),
      );
      if (!mounted || !owner.active) return;
      if (result['id'] is! String ||
          (result['id'] as String).isEmpty ||
          result['status'] is! String ||
          result['amount'] != amount ||
          result['currency'] != currency) {
        throw const ApiFailure(
          kind: FailureKind.server,
          message:
              'The withdrawal response is incomplete. Check Banking & activity before trying again.',
        );
      }
      walletRevision.value++;
      final choice = await owner.navigate(
        () => showWalletActionSheet<String>(
          context,
          (close) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                result['status'] == 'SUCCEEDED'
                    ? 'assets/icons/wallet/withdrawal_successful.png'
                    : 'assets/icons/wallet/transaction_in_progress.png',
                width: BondeMetrics.sheetIconSize(context),
                height: BondeMetrics.sheetIconSize(context),
              ),
              const SizedBox(height: 20),
              Text(
                withdrawalHeading(result['status'] as String),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                withdrawalMessage(result['status'] as String),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Brand.onSurfaceVariant,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              const Divider(),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Transaction details',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 12),
              WalletDetailRow('Bank', widget.account.bank.name),
              WalletDetailRow('Amount', walletMoney(amount, currency)),
              WalletDetailRow(
                'Operation ID',
                result['id'] as String,
                copy: true,
              ),
              const SizedBox(height: 24),
              BondeButton.primary(
                label: 'Done',
                borderRadius: 28,
                onPressed: () => close('wallet'),
              ),
              BondeButton.text(
                label: 'View Receipt',
                foregroundColor: Colors.white,
                onPressed: () => close('receipt'),
              ),
            ],
          ),
        ),
      );
      if (!mounted || !owner.active) return;
      if (choice == 'wallet') {
        context.go(AppRoutes.wallet);
      } else if (choice == 'receipt') {
        await owner.navigate(
          () => walletPush<void>(
            context,
            WalletReceiptScreen(
              result: result,
              account: widget.account,
              repository: widget.repository,
            ),
          ),
        );
      }
    } catch (e) {
      if (walletOwned && owner.active) walletError(e);
    } finally {
      owner.dispose();
      if (identical(_intent, owner)) _intent = null;
      if (walletOwned) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => WalletScaffold(
    title: 'Withdraw',
    body: widget.wallet['currency'] != 'NGN'
        ? const SingleChildScrollView(
            child: WalletErrorView(
              message: 'Bank withdrawals currently support NGN only.',
            ),
          )
        : WalletAmountEntry(
            currency: widget.wallet['currency'] as String,
            busy: _busy,
            onContinue: _confirm,
          ),
  );
}

String withdrawalHeading(String status) => switch (status) {
  'SUCCEEDED' => 'Withdrawal Successful',
  'FAILED' => 'Withdrawal Failed',
  'REVERSED' => 'Withdrawal Reversed',
  'SUPERSEDED' => 'Withdrawal Not Submitted',
  'QUEUED' ||
  'PENDING' ||
  'RUNNING' ||
  'PROCESSING' => 'Withdrawal in progress',
  _ => 'Withdrawal status unavailable',
};
String withdrawalMessage(String status) => switch (status) {
  'SUCCEEDED' => 'Your withdrawal has been confirmed as successful.',
  'FAILED' =>
    'Your withdrawal could not be completed. Check its status before trying again.',
  'REVERSED' =>
    'This withdrawal was reversed. Refresh your wallet to check the returned balance.',
  'SUPERSEDED' =>
    'This request was replaced before submission. No successful payout is confirmed.',
  'QUEUED' || 'PENDING' || 'RUNNING' || 'PROCESSING' =>
    'Your request is still processing. This does not confirm that the recipient has been paid.',
  _ => 'Check Banking & activity for the current outcome before trying again.',
};

int _minor(String amount) {
  final parts = amount.split('.');
  return int.parse(parts.first) * 100 +
      int.parse((parts.length > 1 ? parts[1] : '').padRight(2, '0'));
}

class WalletReceiptScreen extends StatefulWidget {
  const WalletReceiptScreen({
    super.key,
    required this.result,
    required this.account,
    this.repository,
  });
  final Map<String, dynamic> result;
  final WithdrawalAccount account;
  final WalletRepository? repository;
  @override
  State<WalletReceiptScreen> createState() => _WalletReceiptScreenState();
}

class _WalletReceiptScreenState extends State<WalletReceiptScreen>
    with WalletOwnedState<WalletReceiptScreen> {
  late Map<String, dynamic> _result = Map.of(widget.result);
  bool _refreshing = false;
  String? _error;
  Future<void> _refresh() async {
    if (_refreshing || !walletOwned) return;
    final owner = ApprovalActionOwner(context);
    if (!owner.active) {
      owner.dispose();
      return;
    }
    setState(() => _refreshing = true);
    try {
      final record = await withApprovalAction(
        owner,
        () => (widget.repository ?? walletRepository()).operation(
          _result['id'] as String,
        ),
      );
      if (!mounted || !owner.active) return;
      if (record['id'] != widget.result['id'] ||
          record['amount'] != widget.result['amount'] ||
          record['currency'] != widget.result['currency'] ||
          record['status'] is! String) {
        throw const FormatException('Mismatched withdrawal operation');
      }
      setState(() {
        _result = record;
        _error = null;
      });
      walletRevision.value++;
    } catch (_) {
      if (owner.active) {
        setState(
          () => _error =
              'Could not refresh this withdrawal. The last known status is shown.',
        );
      }
    } finally {
      owner.dispose();
      if (walletOwned) setState(() => _refreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) => WalletScaffold(
    title: 'Withdrawal Receipt',
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ClipPath(
          clipper: const ReceiptJaggedClipper(toothWidth: 12, toothHeight: 8),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              color: TransactionColors.surface,
              borderRadius: BorderRadius.zero,
            ),
            child: DefaultTextStyle(
              style: const TextStyle(
                fontFamily: 'Geist',
                fontFamilyFallback: ['Inter'],
                color: Colors.white,
                fontSize: 14,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(
                    child: VectorGraphic(
                      loader: AssetBytesLoader(
                        'assets/logo/receipt-wordmark.svg.vec',
                      ),
                      semanticsLabel: 'Bonde',
                      width: 78.79,
                      height: 24.48,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    withdrawalHeading(_result['status'] as String),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  BondeAmount(
                    walletMoney(
                      _result['amount'] as String,
                      _result['currency'] as String,
                    ),
                    center: true,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Divider(height: 40, color: TransactionColors.border),
                  for (final row in [
                    ('Bank', widget.account.bank.name),
                    ('Account number', widget.account.number),
                    ('Account name', widget.account.name),
                    ('Status', _result['status'] as String),
                    ('Operation ID', _result['id'] as String),
                  ])
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            row.$1,
                            style: const TextStyle(
                              fontSize: 12,
                              color: TransactionColors.muted,
                            ),
                          ),
                          const SizedBox(height: 4),
                          SelectableText(
                            row.$2,
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const Divider(height: 32, color: TransactionColors.border),
                  Text(
                    withdrawalMessage(_result['status'] as String),
                    style: const TextStyle(
                      height: 1.5,
                      fontSize: 12,
                      color: TransactionColors.muted,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'This is an operation record. A bank settlement reference or linked transaction receipt has not been supplied.',
                    style: TextStyle(
                      fontSize: 12,
                      color: TransactionColors.muted,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        if (_error != null)
          Text(_error!, style: const TextStyle(color: Brand.warning)),
        BondeButton.primary(
          label: _refreshing ? 'Checking status…' : 'Refresh status',
          borderRadius: 28,
          onPressed: _refreshing ? null : _refresh,
        ),
      ],
    ),
  );
}

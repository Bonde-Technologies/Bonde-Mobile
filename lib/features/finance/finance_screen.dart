import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/errors/api_failure.dart';
import '../../core/widgets/bonde_balance_card.dart';
import '../../core/widgets/bonde_scaffold.dart';
import '../wallet/data/wallet_repository.dart';
import 'finance_repository.dart';
import 'secure_card_screen.dart';

Map<String, dynamic> _map(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

class FinanceScreen extends StatefulWidget {
  const FinanceScreen({
    super.key,
    required this.repository,
    this.initialSection = 0,
    this.showBack = false,
  });
  final FinanceRepository repository;
  final int initialSection;
  final bool showBack;
  @override
  State<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends State<FinanceScreen> {
  Map<String, dynamic>? _overview;
  Map<String, dynamic>? _pending;
  List<Map<String, dynamic>> _activity = [];
  List<Map<String, dynamic>> _cards = [],
      _operations = [],
      _approvals = [],
      _merchants = [];
  String? _error;
  bool _busy = false;
  late int _section;
  FinanceRepository get _repo => widget.repository;
  @override
  void initState() {
    super.initState();
    _section = widget.initialSection;
    _load();
  }

  Future<void> _load() async {
    try {
      final overview = await _repo.overview();
      final rows = _map(overview['capabilities'])['enabled'] == true
          ? await Future.wait(
              ['cards', 'operations', 'approvals', 'merchants', 'activity'].map(_repo.list),
            )
          : <List<Map<String, dynamic>>>[[], [], [], [], []];
      final pending = await _repo.pending();
      if (mounted) {
        setState(() {
          _pending = pending;
          _overview = overview;
          _cards = rows[0];
          _operations = rows[1];
          _approvals = rows[2];
          _merchants = rows[3];
            _activity = rows[4];
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = _message(e));
    }
  }

  String _message(Object e) => e is ApiFailure
      ? e.message
      : e is StateError
      ? e.message.toString()
      : 'This action could not be completed. Refresh and try again.';
  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      await _load();
      walletRevision.value++;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_message(e))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Map<String, dynamic> get _customer => _map(_overview?['customer']);
  Map<String, dynamic> get _capabilities =>
      _overview!['capabilities'] as Map<String, dynamic>;
  Future<String?> _passcode(String title, {String? details}) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (details != null) Text(details),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              obscureText: true,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(4),
              ],
              decoration: const InputDecoration(
                labelText: 'Your 4-digit passcode',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (controller.text.length == 4) {
                Navigator.pop(context, controller.text);
              }
            },
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    // Dialog exit animations may still be using the controller in this frame.
    WidgetsBinding.instance.addPostFrameCallback((_) => controller.dispose());
    return result;
  }

  Future<void> _command(
    String kind, {
    Map<String, dynamic>? card,
    Map<String, dynamic>? approval,
  }) async {
    Map<String, dynamic>? command;
    if ([
      'ISSUE',
      'ALLOCATE',
      'RETURN',
      'WITHDRAW',
      'RULES',
      'CANCEL',
    ].contains(kind)) {
      command = await showModalBottomSheet<Map<String, dynamic>>(
        context: context,
        isScrollControlled: true,
        builder: (_) => _FinanceCommandForm(
          kind: kind,
          card: card,
          capabilities: _capabilities,
          merchants: _merchants,
          repository: _repo,
        ),
      );
    } else {
      command = {
        'kind': kind,
        'currency': card?['currency'] ?? approval?['currency'] ?? 'NGN',
        'amount': '0.00',
        'fee': '0.00',
        if (card != null) 'cardId': card['id'],
        if (approval != null) 'authorizationId': approval['id'],
      };
    }
    if (command == null || !mounted) return;
    await _confirmCommand(command);
  }

  Future<void> _confirmCommand(Map<String, dynamic> request) async {
    final kind = request['kind'] as String;
    final quote = await _repo.quote(request);
    if (!mounted) return;
    final passcode = await _passcode(
      'Confirm ${_label(kind)}',
      details:
          'Amount: ${request['amount']} ${request['currency']}\nFee: ${request['fee']} ${request['currency']}\nTotal: ${quote['total']} ${request['currency']}',
    );
    if (passcode == null) return;
    final result = await _repo.execute(request, passcode);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result['status'] == 'SUCCEEDED'
              ? (kind == 'APPROVE'
                    ? 'Approved. Retry the purchase at checkout within 5 minutes.'
                    : 'Action completed.')
              : result['status'] == 'FAILED'
              ? 'The action failed. Reserved funds have been returned.'
              : 'Processing. Refresh to check the final result.',
        ),
      ),
    );
  }

  Future<void> _setup() async {
    final data = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _IdentityForm(),
    );
    if (data == null) return;
    await _repo.post('identity/cardholder', data);
    if (_customer['bankAccountId'] != null) return;
    final identity = {
      'identityType': data['identityType'],
      'identityNumber': data['identityNumber'],
    };
    final verification = await _repo.post('identity/bank/initiate', identity);
    if (!mounted) return;
    final otpController = TextEditingController();
    final otp = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Verify your bank identity'),
        content: TextField(
          controller: otpController,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(8),
          ],
          decoration: const InputDecoration(
            labelText: 'Code sent to your registered phone',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, otpController.text),
            child: const Text('Verify'),
          ),
        ],
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => otpController.dispose(),
    );
    if (otp == null) return;
    await _repo.post('identity/bank/complete', {
      ...identity,
      'identityId': verification['identityId'],
      'otp': otp,
    });
  }

  Future<void> _reveal(Map<String, dynamic> card) async {
    final passcode = await _passcode('Show card details');
    if (passcode == null) return;
    final session = await _repo.post('cards/${card['id']}/display-session', {
      'passcode': passcode,
    });
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => SecureCardScreen(
          session: session,
          production: _capabilities['environment'] == 'production',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => BondeScaffold(
    title: 'Wallet & cards',
    showBack: widget.showBack,
    actions: [
      IconButton(
        onPressed: _busy ? null : _load,
        icon: const Icon(Icons.refresh),
        tooltip: 'Refresh',
      ),
    ],
    body: _overview == null
        ? Center(
            child: _error == null
                ? const CircularProgressIndicator()
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!),
                      TextButton(onPressed: _load, child: const Text('Retry')),
                    ],
                  ),
          )
        : RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: const EdgeInsets.all(16),
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                if (_busy) const LinearProgressIndicator(),
                if (_error != null)
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 0, label: Text('Wallet')),
                    ButtonSegment(value: 1, label: Text('Cards')),
                    ButtonSegment(value: 2, label: Text('Approvals')),
                  ],
                  selected: {_section},
                  onSelectionChanged: (values) =>
                      setState(() => _section = values.first),
                ),
                const SizedBox(height: 20),
                if (_capabilities['enabled'] != true)
                  const Text('Live wallets and cards are not available yet.')
                else ...[
                  if (_capabilities['configured'] != true)
                    const Text(
                      'Wallet services are being set up. Funding and card creation will become available when setup is complete.',
                    ),
                  if (_customer['status'] != 'READY') ...[
                    const Text(
                      'Complete your identity and banking setup before funding or creating a card.',
                    ),
                    FilledButton(
                      onPressed: _busy || _capabilities['configured'] != true
                          ? null
                          : () => _run(_setup),
                      child: const Text('Complete identity setup'),
                    ),
                  ],
                  if (_section == 0) ..._wallets(),
                  if (_section == 1) ..._cardList(),
                  if (_section == 2) ..._approvalList(),
                  if (_pending != null)
                    Card(
                      child: ListTile(
                        title: const Text('Previous action needs confirmation'),
                        subtitle: Text(
                          '${_map(_pending!['command'])['amount']} ${_map(_pending!['command'])['currency']}',
                        ),
                        trailing: TextButton(
                          onPressed: _busy
                              ? null
                              : () => _run(
                                  () => _confirmCommand(
                                    _map(_pending!['command']),
                                  ),
                                ),
                          child: const Text('Recover action'),
                        ),
                      ),
                    ),
                  const SizedBox(height: 24),
                  const Text(
                    'Recent actions',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  for (final op in _operations)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(_label(op['kind'] as String)),
                      subtitle: Text(
                        '${op['amount']} ${op['currency']} · ${op['status']}',
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.copy),
                        tooltip: 'Copy reference',
                        onPressed: () => Clipboard.setData(
                          ClipboardData(text: op['id'] as String),
                        ),
                      ),
                    ),
                  if (_operations.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Text('No live actions yet.'),
                    ),
                ],
              ],
            ),
          ),
  );
  List<Widget> _wallets() => [
    for (final wallet
        in (_overview!['wallets'] as List).cast<Map<String, dynamic>>()) ...[
      BondeBalanceCard(
        label: '${wallet['currency']} available',
        balance: '${wallet['currency']} ${wallet['balance']}',
        showFooter: false,
        gain: '',
        tag: null,
      ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(
          'Allocated to cards: ${wallet['allocated']} · Pending: ${wallet['held']}',
        ),
      ),
    ],
    const Text('USD funding and conversion are awaiting programme validation.'),
    const SizedBox(height: 16),
    if (_customer['bankAccountNumber'] != null)
      Card(
        child: ListTile(
          title: const Text('Your NGN deposit account'),
          subtitle: Text(
            '${_customer['bankAccountName']}\n${_customer['bankAccountNumber']} · Safe Haven MFB',
          ),
          isThreeLine: true,
          trailing: IconButton(
            icon: const Icon(Icons.copy),
            tooltip: 'Copy account number',
            onPressed: () => Clipboard.setData(
              ClipboardData(text: _customer['bankAccountNumber'] as String),
            ),
          ),
        ),
      ),
    FilledButton(
      onPressed: _busy || _customer['status'] != 'READY'
          ? null
          : () => _run(() => _command('WITHDRAW')),
      child: const Text('Withdraw to a Nigerian bank'),
    ),
    const SizedBox(height: 20),
    const Text('Wallet activity', style: TextStyle(fontSize:18,fontWeight:FontWeight.bold)),
    for(final row in _activity.where((row)=>['DEPOSIT','WITHDRAWAL'].contains(row['type']))) ListTile(
      title:Text(row['description'] as String? ?? 'Wallet transaction'),
      subtitle:Text('${row['amount']} ${row['currency']} · ${row['status']}'),
      trailing:_map(row['metadata'])['fee'] == null ? null : Text('Fee: ${_map(row['metadata'])['fee']}'),
    ),
  ];
  List<Widget> _cardList() => [
    FilledButton(
      onPressed: _busy || _customer['status'] != 'READY'
          ? null
          : () => _run(() => _command('ISSUE')),
      child: const Text('Create virtual card'),
    ),
    if (_cards.isEmpty)
      const Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'Allocate money from your wallet to create your first card.',
        ),
      ),
    for (final card in _cards)
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${card['nickname'] ?? 'Virtual card'} · ${card['currency']}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text('•••• ${card['cardNumberLast4']} · ${card['status']}'),
              Text(
                'Available allocation: ${card['balance']} ${card['currency']}',
              ),
              if (card['externalReferenceId'] == null)
                const Text(
                  'Your card is being created. Refresh to check its status.',
                )
              else if (card['status'] != 'CANCELLED')
                Wrap(
                  spacing: 8,
                  children: [
                    TextButton(
                      onPressed: _busy ? null : () => _run(() => _reveal(card)),
                      child: const Text('Show details'),
                    ),
                    for (final action in [
                      'ALLOCATE',
                      'RETURN',
                      'RULES',
                      card['status'] == 'ACTIVE' ? 'PAUSE' : 'RESUME',
                      'CANCEL',
                    ])
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => _run(() => _command(action, card: card)),
                        child: Text(_label(action)),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
  ];
  List<Widget> _approvalList() => [
    const Text(
      'An approved purchase must be retried at checkout within 5 minutes. Your card rules and available allocation still apply.',
    ),
    for (final approval in _approvals)
      Card(
        child: ListTile(
          title: Text(
            '${approval['merchantName']} · ${approval['amount']} ${approval['currency']}',
          ),
          subtitle: Text(
            approval['status'] == 'RETRY_APPROVED'
                ? 'Approved for one retry'
                : 'Purchase declined pending your decision',
          ),
          trailing: approval['status'] == 'AWAITING_APPROVAL'
              ? Wrap(
                  children: [
                    IconButton(
                      tooltip: 'Approve retry',
                      onPressed: _busy
                          ? null
                          : () => _run(
                              () => _command('APPROVE', approval: approval),
                            ),
                      icon: const Icon(Icons.check),
                    ),
                    IconButton(
                      tooltip: 'Decline',
                      onPressed: _busy
                          ? null
                          : () => _run(
                              () => _command('DECLINE', approval: approval),
                            ),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                )
              : null,
        ),
      ),
    if (_approvals.isEmpty)
      const Padding(
        padding: EdgeInsets.all(24),
        child: Text('No purchases need approval.'),
      ),
  ];
}

String _label(String kind) => switch (kind) {
  'ISSUE' => 'Create card',
  'ALLOCATE' => 'Add funds',
  'RETURN' => 'Return to wallet',
  'WITHDRAW' => 'Bank withdrawal',
  'PAUSE' => 'Pause',
  'RESUME' => 'Resume',
  'CANCEL' => 'Close card',
  'RULES' => 'Edit rules',
  'APPROVE' => 'Approve retry',
  'DECLINE' => 'Decline',
  _ => kind,
};

class _FinanceCommandForm extends StatefulWidget {
  const _FinanceCommandForm({
    required this.kind,
    required this.card,
    required this.capabilities,
    required this.merchants,
    required this.repository,
  });
  final String kind;
  final Map<String, dynamic>? card;
  final Map<String, dynamic> capabilities;
  final List<Map<String, dynamic>> merchants;
  final FinanceRepository repository;
  @override
  State<_FinanceCommandForm> createState() => _FinanceCommandFormState();
}

class _FinanceCommandFormState extends State<_FinanceCommandForm> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController(),
      _nickname = TextEditingController(),
      _limit = TextEditingController(),
      _monthly = TextEditingController(),
      _uses = TextEditingController();
  final _bank = TextEditingController(), _account = TextEditingController();
  String _currency = 'NGN',
      _rule = '',
      _category = 'GROCERIES',
      _cancellationReason = 'lost';
  String? _merchant, _verifiedName, _error;
  List<Map<String, dynamic>> _banks = [];
  bool _topUp = true, _resolving = false;
  DateTime? _start, _end;
  @override
  void initState() {
    super.initState();
    if (widget.kind == 'WITHDRAW') {
      widget.repository
          .list('banks')
          .then((banks) {
            if (mounted) setState(() => _banks = banks);
          })
          .catchError((Object e) {
            if (mounted) {
              setState(() => _error = 'Could not load banks. Close and retry.');
            }
          });
    }
    _currency = widget.card?['currency'] as String? ?? 'NGN';
    final locks = widget.card?['locks'] as List?;
    final rules = locks?.isNotEmpty == true
        ? _map(_map(locks!.first)['config'])
        : <String, dynamic>{};
    _rule = rules['type'] as String? ?? '';
    _limit.text = rules['maxSpendLimit'] as String? ?? '';
    _monthly.text = rules['monthlyLimit'] as String? ?? '';
    _uses.text = '${rules['usageLimit'] ?? 1}';
    _topUp = rules['allowTopUp'] as bool? ?? true;
    _start = DateTime.tryParse(rules['start'] as String? ?? '');
    _end = DateTime.tryParse(rules['end'] as String? ?? '');
    _merchant = (rules['merchantIds'] as List?)?.firstOrNull as String?;
    _category =
        (rules['categories'] as List?)?.firstOrNull as String? ?? 'GROCERIES';
  }

  @override
  void dispose() {
    for (final c in [
      _amount,
      _nickname,
      _limit,
      _monthly,
      _uses,
      _bank,
      _account,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _money(String? value) =>
      value != null &&
          RegExp(r'^\d{1,12}(\.\d{1,2})?$').hasMatch(value) &&
          value.replaceAll(RegExp(r'[0.]'), '').isNotEmpty
      ? null
      : 'Enter a positive amount with up to 2 decimals';
  Widget _field(
    TextEditingController controller,
    String label, {
    bool money = false,
    ValueChanged<String>? onChanged,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: TextFormField(
      controller: controller,
      keyboardType: money
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      decoration: InputDecoration(labelText: label),
      validator: money ? _money : null,
      onChanged: onChanged,
    ),
  );
  Future<void> _date(bool start) async {
    final selected = start ? _start : _end;
    final initial =
        selected != null &&
            selected.isBefore(DateTime.now().subtract(const Duration(days: 1)))
        ? DateTime.now()
        : selected;
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date != null && mounted) {
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.now(),
      );
      if (time != null) {
        setState(() {
          final value = DateTime(
            date.year,
            date.month,
            date.day,
            time.hour,
            time.minute,
          );
          if (start) {
            _start = value;
          } else {
            _end = value;
          }
        });
      }
    }
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (_rule == 'MERCHANT' && _merchant == null) {
      setState(() => _error = 'Choose a merchant from your verified activity.');
      return;
    }
    if (_rule == 'TIME' &&
        (_start == null || _end == null || !_end!.isAfter(_start!))) {
      setState(() => _error = 'Choose a valid start and end time.');
      return;
    }
    if (widget.kind == 'WITHDRAW' && _verifiedName == null) {
      setState(() => _resolving = true);
      try {
        final bank = _bank.text, account = _account.text;
        final resolved = await widget.repository.post('resolve-account', {
          'bankCode': bank,
          'accountNumber': account,
        });
        if (mounted && bank == _bank.text && account == _account.text) {
          setState(() => _verifiedName = resolved['accountName'] as String);
        }
      } catch (_) {
        if (mounted) {
          setState(
            () => _error =
                'Bank details could not be verified. Check them and try again.',
          );
        }
      } finally {
        if (mounted) setState(() => _resolving = false);
      }
      return;
    }
    if (!mounted) return;
    final fee = widget.kind == 'ISSUE'
        ? _map(_map(widget.capabilities['currencies'])[_currency])['issueFee']
        : widget.kind == 'WITHDRAW'
        ? widget.capabilities['withdrawalFee']
        : '0.00';
    Navigator.pop(context, <String, dynamic>{
      'kind': widget.kind,
      'currency': _currency,
      'amount': ['RULES', 'CANCEL'].contains(widget.kind)
          ? '0.00'
          : _amount.text,
      'fee': fee,
      if (widget.card != null) 'cardId': widget.card!['id'],
      if (widget.kind == 'CANCEL') 'cancellationReason': _cancellationReason,
      if (widget.kind == 'ISSUE' && _nickname.text.isNotEmpty)
        'nickname': _nickname.text,
      if (['ISSUE', 'RULES'].contains(widget.kind))
        'rules': {
          if (_rule.isNotEmpty) 'type': _rule,
          if (_limit.text.isNotEmpty) 'maxSpendLimit': _limit.text,
          if (_monthly.text.isNotEmpty) 'monthlyLimit': _monthly.text,
          'allowTopUp': _topUp,
          if (_rule == 'SELF_DESTRUCT') 'usageLimit': int.tryParse(_uses.text),
          if (_rule == 'CATEGORY') 'categories': [_category],
          if (_rule == 'MERCHANT') 'merchantIds': [_merchant],
          if (_rule == 'TIME') ...{
            'start': _start!.toUtc().toIso8601String(),
            'end': _end!.toUtc().toIso8601String(),
          },
        },
      if (widget.kind == 'WITHDRAW') ...{
        'bankCode': _bank.text,
        'accountNumber': _account.text,
        'accountName': _verifiedName,
      },
    });
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      20,
      20,
      20,
      MediaQuery.viewInsetsOf(context).bottom + 20,
    ),
    child: SingleChildScrollView(
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _label(widget.kind),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (widget.kind == 'ISSUE') ...[
              DropdownButtonFormField<String>(
                initialValue: _currency,
                items: [
                  for (final currency in ['NGN', 'USD'])
                    DropdownMenuItem(
                      value: currency,
                      enabled:
                          _map(
                            _map(widget.capabilities['currencies'])[currency],
                          )['enabled'] ==
                          true,
                      child: Text(
                        '$currency${_map(_map(widget.capabilities['currencies'])[currency])['enabled'] == true ? '' : ' · Coming soon'}',
                      ),
                    ),
                ],
                onChanged: (value) => setState(() => _currency = value!),
              ),
              _field(_nickname, 'Card nickname'),
            ],
            if (!['RULES', 'CANCEL'].contains(widget.kind))
              _field(_amount, 'Amount ($_currency)', money: true),
            if (['ISSUE', 'RULES'].contains(widget.kind)) ...[
              DropdownButtonFormField<String>(
                initialValue: _rule,
                decoration: const InputDecoration(labelText: 'Card rule'),
                items: const [
                  DropdownMenuItem(value: '', child: Text('Standard')),
                  DropdownMenuItem(
                    value: 'SELF_DESTRUCT',
                    child: Text('Limited uses'),
                  ),
                  DropdownMenuItem(
                    value: 'MERCHANT',
                    child: Text('Merchant locked'),
                  ),
                  DropdownMenuItem(value: 'TIME', child: Text('Time window')),
                  DropdownMenuItem(
                    value: 'CATEGORY',
                    child: Text('Category locked'),
                  ),
                  DropdownMenuItem(
                    value: 'BUDGET',
                    child: Text('Monthly budget'),
                  ),
                ],
                onChanged: (value) => setState(() => _rule = value!),
              ),
              _field(_limit, 'Maximum per purchase (optional)'),
              _field(
                _monthly,
                'Monthly spending limit${_rule == 'BUDGET' ? ' (required)' : ' (optional)'}',
              ),
              if (_rule == 'SELF_DESTRUCT')
                _field(_uses, 'Number of purchases'),
              if (_rule == 'MERCHANT')
                DropdownButtonFormField<String>(
                  initialValue: _merchant,
                  decoration: const InputDecoration(
                    labelText: 'Merchant from your activity',
                  ),
                  items: [
                    for (final merchant in widget.merchants)
                      DropdownMenuItem(
                        value: merchant['merchantId'] as String,
                        child: Text(merchant['merchantName'] as String),
                      ),
                  ],
                  onChanged: (value) => setState(() => _merchant = value),
                ),
              if (_rule == 'CATEGORY')
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  items: [
                    for (final category in [
                      'GROCERIES',
                      'FOOD_RESTAURANT',
                      'TRAVEL_HOTEL',
                      'ENTERTAINMENT',
                      'SHOPPING',
                      'ELECTRICITY',
                    ])
                      DropdownMenuItem(
                        value: category,
                        child: Text(category.replaceAll('_', ' ')),
                      ),
                  ],
                  onChanged: (value) => setState(() => _category = value!),
                ),
              if (_rule == 'TIME') ...[
                TextButton(
                  onPressed: () => _date(true),
                  child: Text(
                    _start?.toLocal().toString() ?? 'Choose start time',
                  ),
                ),
                TextButton(
                  onPressed: () => _date(false),
                  child: Text(_end?.toLocal().toString() ?? 'Choose end time'),
                ),
              ],
              SwitchListTile(
                title: const Text('Allow later top-ups'),
                value: _topUp,
                onChanged: (value) => setState(() => _topUp = value),
              ),
            ],
            if (widget.kind == 'CANCEL') ...[
              const Text(
                'Closing this card is permanent. Available allocation returns to your wallet after the issuer confirms closure.',
              ),
              DropdownButtonFormField<String>(
                initialValue: _cancellationReason,
                decoration: const InputDecoration(labelText: 'Reason'),
                items: const [
                  DropdownMenuItem(
                    value: 'lost',
                    child: Text('Card details lost'),
                  ),
                  DropdownMenuItem(
                    value: 'stolen',
                    child: Text('Card details stolen'),
                  ),
                ],
                onChanged: (value) =>
                    setState(() => _cancellationReason = value!),
              ),
            ],
            if (widget.kind == 'WITHDRAW') ...[
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(labelText: 'Bank'),
                items: [
                  for (final bank in _banks)
                    DropdownMenuItem(
                      value: bank['code'] as String,
                      child: Text(bank['name'] as String),
                    ),
                ],
                onChanged: _resolving
                    ? null
                    : (value) => setState(() {
                        _bank.text = value!;
                        _verifiedName = null;
                      }),
              ),
              _field(
                _account,
                'Account number',
                onChanged: (_) => setState(() => _verifiedName = null),
              ),
              if (_verifiedName != null)
                Text('Verified recipient: $_verifiedName'),
            ],
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            FilledButton(
              onPressed: _resolving ? null : _submit,
              child: Text(
                _resolving
                    ? 'Verifying…'
                    : widget.kind == 'WITHDRAW' && _verifiedName == null
                    ? 'Verify recipient'
                    : 'Review action',
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _IdentityForm extends StatefulWidget {
  const _IdentityForm();
  @override
  State<_IdentityForm> createState() => _IdentityFormState();
}

class _IdentityFormState extends State<_IdentityForm> {
  final _form = GlobalKey<FormState>();
  final fields = {
    for (final field in [
      'firstName',
      'lastName',
      'dob',
      'identityNumber',
      'line1',
      'city',
      'state',
      'postalCode',
    ])
      field: TextEditingController(),
  };
  String _type = 'BVN';
  @override
  void dispose() {
    for (final controller in fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      20,
      20,
      20,
      MediaQuery.viewInsetsOf(context).bottom + 20,
    ),
    child: SingleChildScrollView(
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Identity & bank setup',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const Text('Use the legal details registered with your bank.'),
            DropdownButtonFormField<String>(
              initialValue: _type,
              items: const [
                DropdownMenuItem(value: 'BVN', child: Text('BVN')),
                DropdownMenuItem(value: 'NIN', child: Text('NIN')),
              ],
              onChanged: (value) => setState(() => _type = value!),
            ),
            for (final field in fields.entries)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: TextFormField(
                  controller: field.value,
                  obscureText: field.key == 'identityNumber',
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(
                    labelText: const {
                      'firstName': 'Legal first name',
                      'lastName': 'Legal last name',
                      'dob': 'Date of birth (YYYY-MM-DD)',
                      'identityNumber': 'Identity number',
                      'line1': 'Residential address',
                      'city': 'City',
                      'state': 'State',
                      'postalCode': 'Postal code',
                    }[field.key],
                  ),
                  validator: (value) =>
                      value == null || value.trim().isEmpty ? 'Required' : null,
                ),
              ),
            FilledButton(
              onPressed: () {
                if (_form.currentState!.validate()) {
                  Navigator.pop(context, <String, dynamic>{
                    for (final field in fields.entries)
                      field.key: field.value.text.trim(),
                    'identityType': _type,
                  });
                }
              },
              child: const Text('Continue verification'),
            ),
          ],
        ),
      ),
    ),
  );
}

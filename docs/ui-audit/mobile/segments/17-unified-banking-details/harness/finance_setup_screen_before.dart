import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/models/session_state.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/state/finance_revision.dart';
import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:bonde/core/widgets/bonde_page_skeleton.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'package:bonde/core/widgets/bonde_status_chip.dart';
import 'package:bonde/core/widgets/error_view.dart';
import 'package:bonde/features/wallet/presentation/widgets/wallet_widgets.dart';
import 'package:bonde/features/finance/finance_confirmation.dart';
import 'package:bonde/features/finance/finance_handoff_owner.dart';
import 'package:bonde/features/finance/finance_repository.dart';

Future<bool> ensureFinanceReady(
  BuildContext context, {
  bool bankingOnly = false,
  FinanceHandoffOwner? owner,
  FinanceRepository? repository,
}) async {
  final lease = owner ?? FinanceHandoffOwner(context);
  final repo = repository ?? FinanceRepository(getIt<ApiClient>());
  try {
    lease.check();
    repo.bindHandoff(
      FinanceRequestScope(
        cancel: lease.cancel,
        isActive: () => lease.active,
        owner: lease.account!,
      ),
    );
    bool ready(Map<String, dynamic> value) =>
        value['userId'] == lease.account &&
        value['customer'] is Map &&
        (value['customer'] as Map)[bankingOnly ? 'bankStatus' : 'status'] ==
            'READY';
    final first = await repo.overview();
    lease.check();
    if (ready(first)) return true;
    await lease.navigate<void>(
      () => Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => FinanceSetupScreen(onAbandoned: lease.retire),
        ),
      ),
    );
    lease.check();
    final updated = await repo.overview();
    lease.check();
    return ready(updated);
  } on ApiFailure catch (failure) {
    if (failure.kind == FailureKind.cancelled) return false;
    rethrow;
  } finally {
    if (owner == null) lease.dispose();
  }
}

String financeBankStatus(Map<String, dynamic>? overview) {
  if (overview == null || !overview.containsKey('customer')) return 'UNKNOWN';
  final customer = overview['customer'];
  if (customer == null) return 'PENDING';
  if (customer is! Map || customer['bankStatus'] is! String) return 'UNKNOWN';
  return customer['bankStatus'] as String;
}

Uri flutterwaveConsentUri(String value) {
  final uri = Uri.parse(value);
  if (uri.scheme != 'https' ||
      !(uri.host == 'myflutterwave.com' ||
          uri.host.endsWith('.myflutterwave.com')) ||
      uri.userInfo.isNotEmpty ||
      uri.hasPort) {
    throw const FormatException('Invalid Flutterwave consent destination');
  }
  return uri;
}

class FinanceSetupScreen extends StatefulWidget {
  const FinanceSetupScreen({
    super.key,
    this.repository,
    this.openConsent,
    this.onAbandoned,
  });
  final VoidCallback? onAbandoned;
  final Future<bool> Function(Uri)? openConsent;
  final FinanceRepository? repository;
  @override
  State<FinanceSetupScreen> createState() => _FinanceSetupScreenState();
}

class _FinanceSetupScreenState extends State<FinanceSetupScreen>
    with WidgetsBindingObserver {
  late final _repo = widget.repository ?? FinanceRepository(getIt<ApiClient>());
  Map<String, dynamic>? _overview, _pending, _identityDraft;
  List<Map<String, dynamic>> _operations = [];
  bool _busy = false,
      _uncertain = false,
      _fresh = false,
      _sessionLost = false,
      _formOpen = false,
      _external = false;
  String? _error, _consentUrl;
  FinanceHandoffOwner? _lease, _anchor;
  final _identityKey = GlobalKey<_IdentityFormState>();
  Map<String, dynamic> get _customer => _overview?['customer'] is Map
      ? Map<String, dynamic>.from(_overview!['customer'] as Map)
      : {};
  String get _bankStatus => financeBankStatus(_overview);
  bool _eligible(Map<String, dynamic> value) {
    final status = financeBankStatus(value);
    final caps = value['capabilities'];
    final customer = value['customer'];
    if (caps is! Map) return false;
    if (status == 'PENDING') {
      return caps['bankingConfigured'] == true &&
          caps['bankingProvider'] == 'flutterwave';
    }
    return status == 'READY' &&
        customer is Map &&
        customer['sudoStatus'] == 'PENDING' &&
        customer['status'] != 'READY' &&
        caps['configured'] == true;
  }

  bool get _setupAvailable =>
      !_uncertain &&
      _fresh &&
      !_sessionLost &&
      _overview != null &&
      _eligible(_overview!);
  bool get _provisioning =>
      _bankStatus == 'PROCESSING' || _customer['sudoStatus'] == 'PROCESSING';
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_run(_load));
    });
  }

  void _retire(FinanceHandoffOwner owner) {
    widget.onAbandoned?.call();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !identical(_lease, owner)) return;
      _identityKey.currentState?.retire();
      final anchor = _anchor;
      final state = anchor?.session?.state;
      final changed =
          anchor?.session == null ||
          anchor?.session?.enrollmentRevision != anchor?.revision ||
          state is! SessionAuthenticated ||
          state.user?.id != anchor?.account;
      setState(() {
        _busy = false;
        _identityDraft = null;
        _fresh = false;
        _consentUrl = null;
        _sessionLost = changed;
        if (changed) {
          _overview = null;
          _operations = [];
          _pending = null;
        }
        _error = changed
            ? 'Your session changed. Reopen banking from your current account.'
            : _uncertain
            ? 'Submission was interrupted. Refresh status before trying again.'
            : 'Banking setup paused. Refresh status to continue.';
      });
    });
  }

  @override
  void dispose() {
    _lease?.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _external) {
      if (_busy && (_lease?.active ?? false)) {
        _resumeRequested = true;
        return;
      }
      _external = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_busy && !_sessionLost) unawaited(_run(_refreshStatus));
      });
      WidgetsBinding.instance.scheduleFrame();
    }
  }

  Future<void> _run(Future<void> Function(FinanceHandoffOwner) action) async {
    if (_busy || _sessionLost || !mounted) return;
    _lease?.dispose();
    late FinanceHandoffOwner owner;
    owner = FinanceHandoffOwner(
      context,
      session: _anchor?.session,
      revision: _anchor?.revision,
      account: _anchor?.account,
      onRetired: () => _retire(owner),
    );
    _anchor ??= owner;
    _lease = owner;
    if (!owner.active) {
      owner.retire();
      return;
    }
    _repo.bindHandoff(
      FinanceRequestScope(
        cancel: owner.cancel,
        isActive: () => owner.active,
        owner: owner.account!,
      ),
    );
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action(owner);
    } catch (error) {
      if (owner.active && mounted) {
        setState(() {
          _fresh = false;
          _consentUrl = null;
          final rejected =
              error is ApiFailure && [400, 422].contains(error.statusCode);
          if (rejected) _uncertain = false;
          _error = _uncertain
              ? 'We could not confirm submission. Refresh status before trying again.'
              : error is ApiFailure
              ? error.message
              : 'Could not complete this action. Refresh status to retry.';
        });
      }
    } finally {
      if (mounted && identical(_lease, owner) && owner.active) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _load(FinanceHandoffOwner owner) async {
    owner.check();
    final overview = await _repo.overview();
    owner.check();
    if (overview['userId'] != owner.account) {
      owner.retire();
      return;
    }
    String? consentUrl, warning;
    if (financeBankStatus(overview) == 'PROCESSING') {
      try {
        final consent = await _repo.bankConsent();
        owner.check();
        final value = consent['consentUrl'];
        if (value != null) {
          if (consent['processing'] != true || value is! String) {
            throw const FormatException('Unconfirmed consent');
          }
          consentUrl = flutterwaveConsentUri(value).toString();
        }
      } catch (_) {
        owner.check();
        warning = 'Could not check consent status. Refresh status to retry.';
      }
    }
    final operations = await _repo.list('operations');
    owner.check();
    final pending = await _repo.pending();
    owner.check();
    setState(() {
      _overview = overview;
      _operations = operations;
      _pending = pending;
      _consentUrl = consentUrl;
      _fresh = true;
      _uncertain = false;
      _error = warning;
    });
    financeRevision.value++;
  }

  Future<void> _refreshStatus(FinanceHandoffOwner owner) async {
    // Always read authoritative state before reconciling or allowing a new attempt.
    await _load(owner);
    owner.check();
    if (_provisioning || _bankStatus == 'REVIEW') {
      await _repo.post('identity/reconcile', {});
      owner.check();
      await _load(owner);
    }
  }

  Future<void> _recover(FinanceHandoffOwner owner) async {
    owner.check();
    if (_pending == null) return;
    final command = Map<String, dynamic>.from(_pending!['command'] as Map);
    final passcode = await owner.navigate<String>(
      () => confirmFinance(
        context,
        reason:
            'Retry ${command['kind']}: ${command['amount']} ${command['currency']}. Fee ${command['fee']}.',
      ),
    );
    owner.check();
    if (passcode == null) return;
    await _repo.execute(command, passcode);
    owner.check();
    await _load(owner);
  }

  Future<void> _setup(FinanceHandoffOwner owner) async {
    await _load(owner);
    owner.check();
    if (!_setupAvailable) return;
    final profile = await _repo.profile();
    owner.check();
    if (profile['id'] != owner.account || profile['emailVerified'] != true) {
      owner.retire();
      return;
    }
    TransitionRoute<Map<String, dynamic>>? route;
    _formOpen = true;
    Map<String, dynamic>? data;
    try {
      data = await owner.navigate<Map<String, dynamic>>(() async {
        final result = await showModalBottomSheet<Map<String, dynamic>>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          showDragHandle: true,
          builder: (sheetContext) {
            route =
                ModalRoute.of(sheetContext)
                    as TransitionRoute<Map<String, dynamic>>?;
            return _IdentityForm(
              key: _identityKey,
              owner: owner,
              initialPhone: profile['phone'] as String? ?? '',
              initialValues: _identityDraft,
              needsBank: _bankStatus != 'READY',
            );
          },
        );
        await route?.completed;
        return result;
      });
    } finally {
      if (mounted) {
        setState(() => _formOpen = false);
      } else {
        _formOpen = false;
      }
    }
    owner.check();
    if (data == null) return;
    _identityDraft = Map<String, dynamic>.from(data);
    await _load(owner);
    owner.check();
    if (!_setupAvailable) return;
    final payload = Map<String, dynamic>.from(data);
    final phone = payload.remove('phone') as String;
    if (phone != profile['phone']) {
      await _repo.updatePhone(phone);
      owner.check();
    }
    final bank = _bankStatus != 'READY';
    if (!bank) {
      payload.remove('accountNumber');
      payload.remove('bankCode');
      payload.remove('consent');
    }
    _uncertain = true;
    final result = await _repo.post(
      bank ? 'identity/bank/flutterwave' : 'identity/cardholder',
      payload,
    );
    owner.check();
    if (result['processing'] != true &&
        result['ready'] != true &&
        result['completed'] != true) {
      throw const FormatException('Unconfirmed setup response');
    }
    _identityDraft = null;
    await _load(owner);
    owner.check();
  }

  Future<void> _openConsent(FinanceHandoffOwner owner) async {
    await _load(owner);
    owner.check();
    if (_consentUrl == null) return;
    final uri = flutterwaveConsentUri(_consentUrl!);
    _external = true;
    final opened =
        await (widget.openConsent?.call(uri) ??
            launchUrl(uri, mode: LaunchMode.externalApplication));
    if (!owner.active) return;
    if (!opened) {
      _external = false;
      throw StateError('Could not open identity consent');
    }
    // An inactive-only launcher return may arrive before its Future completes.
    if (_resumeRequested) {
      _resumeRequested = false;
      _external = false;
      await _refreshStatus(owner);
    }
  }

  bool _resumeRequested = false;

  @override
  Widget build(BuildContext context) => PopScope<Object?>(
    canPop: !_formOpen,
    child: BondeScaffold(
      title: 'Banking & activity',
      body: RefreshIndicator(
        onRefresh: () => _run(_refreshStatus),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (_error != null)
              ErrorView(
                message: _error!,
                compact: _overview != null,
                onRetry: _busy || _sessionLost ? null : () => _run(_refreshStatus),
              ),
            if (_overview == null && _error == null) const BondePageSkeleton(),
            if (_overview != null) ...[
              WalletPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.account_balance_outlined,
                      color: Brand.primary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Banking verification',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    BondeStatusChip(
                      label: !_fresh || _bankStatus == 'UNKNOWN'
                          ? 'Check status'
                          : _bankStatus == 'REVIEW'
                          ? 'Verification needs review'
                          : _bankStatus == 'READY'
                          ? 'Bank account verified'
                          : _provisioning
                          ? 'Verification processing'
                          : 'Verification required',
                      color: _bankStatus == 'READY'
                          ? Brand.success
                          : Brand.warning,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      !_fresh || _bankStatus == 'UNKNOWN'
                          ? 'Refresh to confirm your banking status before starting setup.'
                          : _bankStatus == 'REVIEW'
                          ? 'Your bank setup needs support review. Refresh to check for updates before trying again.'
                          : _customer['status'] == 'READY'
                          ? 'Your banking verification is complete.'
                          : _bankStatus == 'READY'
                          ? 'Your deposit account is ready. Complete card setup using the same verified legal details.'
                          : 'Verify your identity to receive bank deposits and issue cards. Bank setup may complete asynchronously; use Refresh status to check.',
                    ),
                    const SizedBox(height: 20),
                    if (_customer['status'] != 'READY')
                      BondeButton.primary(
                        showProcessing: false,
                        onPressed:
                            _busy ||
                                _provisioning ||
                                _bankStatus == 'REVIEW' ||
                                !_setupAvailable
                            ? null
                            : () => _run(_setup),
                        label: _bankStatus == 'READY'
                            ? 'Complete card setup'
                            : 'Complete banking verification',
                      ),
                    if (_consentUrl != null && _bankStatus == 'PROCESSING')
                      BondeButton.primary(
                        onPressed: _busy ? null : () => _run(_openConsent),
                        label: 'Continue Flutterwave consent',
                      ),
                    if (_provisioning)
                      Text(
                        _consentUrl == null
                            ? 'Waiting for a provider update. Refresh status to check your next step.'
                            : 'Complete BVN consent on Flutterwave, then return here. We check your verification when you return. You can also tap Refresh status.',
                      ),
                    if (_customer['bankAccountNumber'] != null)
                      ListTile(
                        title: Text(
                          '${_customer['bankName'] ?? 'Flutterwave'} · NGN',
                        ),
                        subtitle: Text(
                          '${_customer['bankAccountName']}\n${_customer['bankAccountNumber']}',
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Text('USD cards and conversion are currently unavailable.'),
              if (_pending != null)
                BondeButton.primary(
                  onPressed: _busy ? null : () => _run(_recover),
                  label: 'Recover pending action',
                ),
              const SizedBox(height: 20),
              Text(
                'Recent financial actions',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (_operations.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text('No financial actions yet.'),
                ),
              for (final operation in _operations)
                ListTile(
                  title: Text('${operation['kind']} · ${operation['status']}'),
                  subtitle: Text(
                    '${operation['amount']} ${operation['currency']} · Fee ${operation['fee']}\n${operation['id']}',
                  ),
                ),
              BondeButton.outlined(
                onPressed: _busy ? null : () => _run(_refreshStatus),
                label: 'Refresh status',
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

class _IdentityForm extends StatefulWidget {
  const _IdentityForm({
    super.key,
    required this.owner,
    required this.initialPhone,
    this.initialValues,
    this.needsBank = true,
  });
  final FinanceHandoffOwner owner;
  final Map<String, dynamic>? initialValues;
  final bool needsBank;
  final String initialPhone;
  @override
  State<_IdentityForm> createState() => _IdentityFormState();
}

class _IdentityFormState extends State<_IdentityForm> {
  bool _settled = false, _retired = false, _dateOpen = false;
  bool get _active =>
      mounted &&
      !_settled &&
      !_retired &&
      widget.owner.owned &&
      (ModalRoute.of(context)?.isCurrent ?? true);
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_settled &&
        !_dateOpen &&
        !(ModalRoute.of(context)?.isCurrent ?? true)) {
      widget.owner.retire();
    }
  }

  void retire() {
    if (!mounted) return;
    setState(() {
      _retired = true;
      for (final c in fields.values) {
        c.clear();
      }
      _consent = false;
    });
    if (!_settled && (ModalRoute.of(context)?.isCurrent ?? false)) {
      _settled = true;
      Navigator.of(context).pop();
    }
  }

  void _submit() {
    if (!_active) return;
    if (_form.currentState!.validate()) {
      setState(() => _settled = true);
      Navigator.pop(context, <String, dynamic>{
        for (final field in fields.entries) field.key: field.value.text.trim(),
        'identityType': _type,
        if (widget.needsBank) 'consent': _consent,
      });
    }
  }

  final _form = GlobalKey<FormState>();
  late final fields = {
    'phone': TextEditingController(
      text: widget.initialValues?['phone'] as String? ?? widget.initialPhone,
    ),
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
      field: TextEditingController(
        text: widget.initialValues?[field] as String? ?? '',
      ),
  };
  String _type = 'BVN';
  late bool _consent = widget.initialValues?['consent'] == true;
  @override
  void dispose() {
    for (final controller in fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    if (!_active) return;
    _dateOpen = true;
    final now = DateUtils.dateOnly(DateTime.now());
    final initial = DateTime.tryParse(fields['dob']!.text);
    final date = await showDatePicker(
      context: context,
      initialDate: initial != null && validBirthDate(fields['dob']!.text)
          ? initial
          : DateTime(now.year - 18, now.month, now.day),
      firstDate: DateTime(1900),
      lastDate: now.subtract(const Duration(days: 1)),
      initialEntryMode: DatePickerEntryMode.calendarOnly,
      initialDatePickerMode: DatePickerMode.year,
      helpText: 'Select date of birth',
    );
    _dateOpen = false;
    if (date != null && _active) {
      fields['dob']!.text =
          '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    }
  }

  void _close() {
    if (mounted && !_settled && (ModalRoute.of(context)?.isCurrent ?? false)) {
      setState(() => _settled = true);
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight:
            MediaQuery.sizeOf(context).height -
            MediaQuery.viewInsetsOf(context).bottom -
            MediaQuery.paddingOf(context).top -
            24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: SizedBox(
                width: 44,
                height: 44,
                child: IconButton(
                  key: const ValueKey('legacy-identity-close'),
                  tooltip: 'Close identity setup',
                  onPressed: _settled ? null : _close,
                  icon: const Icon(Icons.close),
                ),
              ),
            ),
          ),
          if (_retired)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text('Setup paused. Close and refresh status.'),
            )
          else
            Flexible(
              fit: FlexFit.loose,
              child: SingleChildScrollView(
                key: const ValueKey('legacy-identity-scroll'),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                child: Form(
                  key: _form,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Identity & bank setup',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Use your legal details and BVN. Flutterwave opens a secure consent page to verify your BVN. Return here after completing consent; we will check your verification.',
                      ),
                      const SizedBox(height: 20),
                      DropdownButtonFormField<String>(
                        decoration: const InputDecoration(
                          labelText: 'Identity type',
                        ),
                        initialValue: _type,
                        items: [
                          const DropdownMenuItem(
                            value: 'BVN',
                            child: Text('BVN'),
                          ),
                        ],
                        onChanged: (value) => setState(() => _type = value!),
                      ),
                      for (final field in fields.entries)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: TextFormField(
                            key: ValueKey('identity-${field.key}'),
                            controller: field.value,
                            readOnly: field.key == 'dob',
                            onTap: field.key == 'dob' ? _pickDate : null,
                            autovalidateMode:
                                AutovalidateMode.onUserInteraction,
                            obscureText:
                                field.key == 'identityNumber' ||
                                field.key == 'accountNumber',
                            keyboardType: field.key == 'phone'
                                ? TextInputType.phone
                                : [
                                    'dob',
                                    'identityNumber',
                                    'accountNumber',
                                    'postalCode',
                                  ].contains(field.key)
                                ? TextInputType.number
                                : TextInputType.text,
                            inputFormatters: field.key == 'identityNumber'
                                ? [
                                    FilteringTextInputFormatter.digitsOnly,
                                    LengthLimitingTextInputFormatter(11),
                                  ]
                                : null,
                            textInputAction: TextInputAction.next,
                            autocorrect: false,
                            enableSuggestions: false,
                            decoration: InputDecoration(
                              floatingLabelBehavior:
                                  FloatingLabelBehavior.always,
                              hintText: field.key == 'dob'
                                  ? 'Choose your date of birth'
                                  : null,
                              helperText: field.key == 'identityNumber'
                                  ? 'Enter all 11 digits of your BVN.'
                                  : null,
                              errorMaxLines: 3,
                              suffixIcon: field.key == 'dob'
                                  ? IconButton(
                                      tooltip: 'Choose date of birth',
                                      icon: const Icon(
                                        Icons.calendar_month_outlined,
                                      ),
                                      onPressed: _pickDate,
                                    )
                                  : null,
                              labelText: const {
                                'phone': 'Contact phone (+234...)',
                                'firstName': 'Legal first name',
                                'lastName': 'Legal last name',
                                'dob': 'Date of birth',
                                'identityNumber': 'BVN (11 digits)',
                                'accountNumber':
                                    'Your existing bank account number',
                                'line1': 'Residential address',
                                'city': 'City',
                                'state': 'State',
                                'postalCode': 'Postal code',
                              }[field.key],
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return field.key == 'dob'
                                    ? 'Choose your date of birth from the calendar.'
                                    : field.key == 'identityNumber'
                                    ? 'Enter your 11-digit BVN.'
                                    : 'Please complete this field.';
                              }
                              if (field.key == 'accountNumber' &&
                                  !RegExp(r'^\d{10}$').hasMatch(value.trim())) {
                                return 'Enter your 10-digit account number';
                              }
                              if (field.key == 'dob' &&
                                  !validBirthDate(value.trim())) {
                                return 'Choose your correct date of birth from the calendar. It must be before today.';
                              }
                              if (field.key == 'phone' &&
                                  !RegExp(
                                    r'^\+[1-9]\d{7,14}$',
                                  ).hasMatch(value.trim())) {
                                return 'Use international format, for example +234...';
                              }
                              if (field.key == 'identityNumber' &&
                                  !RegExp(r'^\d{11}$').hasMatch(value.trim())) {
                                return 'Your BVN must contain exactly 11 digits. You entered ${value.trim().length}.';
                              }
                              return null;
                            },
                          ),
                        ),
                      const SizedBox(height: 20),
                      if (widget.needsBank)
                        FormField<bool>(
                          validator: (_) => _consent
                              ? null
                              : 'Consent is required to create your deposit account',
                          builder: (state) => Column(
                            children: [
                              CheckboxListTile(
                                contentPadding: EdgeInsets.zero,
                                value: _consent,
                                title: const Text(
                                  'I consent to Flutterwave validating my identity and creating a dedicated deposit account.',
                                ),
                                onChanged: (v) {
                                  setState(() => _consent = v ?? false);
                                  state.didChange(v);
                                },
                              ),
                              if (state.hasError)
                                Text(
                                  state.errorText!,
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          if (!_retired)
            Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                8,
                20,
                16 + MediaQuery.paddingOf(context).bottom,
              ),
              child: FilledButton(
                key: const ValueKey('legacy-identity-continue'),
                onPressed: _settled ? null : _submit,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(double.infinity, 56),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                  textStyle: const TextStyle(
                    fontFamily: 'Geist',
                    fontSize: 16,
                    height: 24 / 16,
                    fontWeight: FontWeight.w600,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Continue verification',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class BirthDateInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    String format(String text) {
      final digits = text.replaceAll(RegExp(r'[^0-9]'), '');
      final value = digits.substring(0, digits.length.clamp(0, 8));
      return [
        value.substring(0, value.length.clamp(0, 4)),
        if (value.length > 4) value.substring(4, value.length.clamp(4, 6)),
        if (value.length > 6) value.substring(6),
      ].join('-');
    }

    final formatted = format(newValue.text);
    final cursor = newValue.selection.extentOffset.clamp(
      0,
      newValue.text.length,
    );
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(
        offset: format(
          newValue.text.substring(0, cursor),
        ).length.clamp(0, formatted.length),
      ),
    );
  }
}

bool validBirthDate(String value) {
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) return false;
  final date = DateTime.tryParse(value);
  if (date == null ||
      date.year < 1900 ||
      !date.isBefore(DateUtils.dateOnly(DateTime.now()))) {
    return false;
  }
  return date.year == int.parse(value.substring(0, 4)) &&
      date.month == int.parse(value.substring(5, 7)) &&
      date.day == int.parse(value.substring(8));
}

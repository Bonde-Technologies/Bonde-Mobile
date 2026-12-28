import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/errors/api_failure.dart';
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
import 'package:bonde/features/finance/finance_repository.dart';

Future<bool> ensureFinanceReady(
  BuildContext context, {
  bool bankingOnly = false,
}) async {
  final repository = FinanceRepository(getIt<ApiClient>());
  bool ready(Map<String, dynamic> value) =>
      (value['customer'] as Map<String, dynamic>?)?[bankingOnly
          ? 'bankStatus'
          : 'status'] ==
      'READY';
  final overview = await repository.overview();
  if (ready(overview)) {
    return true;
  }
  if (!context.mounted) return false;
  await Navigator.of(
    context,
  ).push<void>(MaterialPageRoute(builder: (_) => const FinanceSetupScreen()));
  final updated = await repository.overview();
  return ready(updated);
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
  const FinanceSetupScreen({super.key, this.repository, this.openConsent});
  final Future<bool> Function(Uri)? openConsent;
  final FinanceRepository? repository;
  @override
  State<FinanceSetupScreen> createState() => _FinanceSetupScreenState();
}

class _FinanceSetupScreenState extends State<FinanceSetupScreen>
    with WidgetsBindingObserver {
  late final _repo = widget.repository ?? FinanceRepository(getIt<ApiClient>());
  Map<String, dynamic>? _overview;
  Map<String, dynamic>? _pending;
  List<Map<String, dynamic>> _operations = [];
  bool _busy = false;
  String? _error;
  String? _consentUrl;
  Map<String, dynamic>? _identityDraft;
  bool _resumeRequested = false;
  Map<String, dynamic> get _customer =>
      (_overview?['customer'] as Map<String, dynamic>?) ?? {};
  bool get _setupAvailable =>
      ((_overview?['capabilities'] as Map<String, dynamic>?) ??
          {})[_customer['bankStatus'] == 'READY'
          ? 'configured'
          : 'bankingConfigured'] ==
      true;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initialize();
  }

  Future<void> _initialize() async {
    await _load();
    if (mounted && _provisioning) await _run(_refreshStatus);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed ||
        (!_provisioning && _consentUrl == null)) {
      return;
    }
    if (_busy) {
      _resumeRequested = true;
    } else {
      _run(_refreshStatus);
    }
  }

  Future<void> _load() async {
    try {
      final overview = await _repo.overview();
      final consent =
          (overview['customer'] as Map?)?['bankStatus'] == 'PROCESSING'
          ? await _repo.bankConsent()
          : null;
      final operations = await _repo.list('operations');
      final pending = await _repo.pending();
      financeRevision.value++;
      if (mounted) {
        setState(() {
          _overview = overview;
          _consentUrl = consent?['consentUrl'] as String?;
          _operations = operations;
          _pending = pending;
          _error = null;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is ApiFailure
              ? error.message
              : 'Could not load banking details.',
        );
      }
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
      await _load();
    } catch (error) {
      await _load();
      if (mounted) {
        setState(
          () => _error = error is ApiFailure
              ? error.message
              : 'Could not complete this action. Please retry.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        if (_resumeRequested) {
          _resumeRequested = false;
          if (_provisioning) await _run(_refreshStatus);
        }
      }
    }
  }

  bool get _provisioning =>
      _customer['bankStatus'] == 'PROCESSING' ||
      _customer['sudoStatus'] == 'PROCESSING';
  Future<void> _refreshStatus() async {
    if (_provisioning || _customer['bankStatus'] == 'REVIEW') {
      await _repo.post('identity/reconcile', {});
    }
    await _load();
  }

  Future<void> _recover() async {
    final command = Map<String, dynamic>.from(_pending!['command'] as Map);
    final passcode = await confirmFinance(
      context,
      reason:
          'Retry ${command['kind']}: ${command['amount']} ${command['currency']}. Fee ${command['fee']}.',
    );
    if (passcode == null) return;
    await _repo.execute(command, passcode);
  }

  Future<void> _setup() async {
    final profile = await _repo.profile();
    if (!mounted) return;
    final data = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _IdentityForm(
        initialPhone: profile['phone'] as String? ?? '',
        initialValues: _identityDraft,
        banks: const [],
        needsBank: _customer['bankStatus'] != 'READY',
      ),
    );
    if (data == null) return;
    _identityDraft = Map<String, dynamic>.from(data);
    final phone = data.remove('phone') as String;
    if (phone != profile['phone']) await _repo.updatePhone(phone);
    if (_customer['bankStatus'] != 'READY') {
      final result = await _repo.post('identity/bank/flutterwave', data);
      _identityDraft = null;
      final consentUrl = result['consentUrl'] as String?;
      if (consentUrl != null) {
        _consentUrl = consentUrl;
        await _openConsent();
      }
      return;
    }
    data.remove('accountNumber');
    data.remove('bankCode');
    data.remove('consent');
    // The selected bank verifies identity before any Sudo cardholder is created.
    // The separate Bonde SMS verification flag is not changed by this flow.
    if (_customer['sudoStatus'] != 'READY') {
      await _repo.post('identity/cardholder', data);
      _identityDraft = null;
    }
  }

  Future<void> _openConsent() async {
    final uri = flutterwaveConsentUri(_consentUrl!);
    final opened =
        await (widget.openConsent?.call(uri) ??
            launchUrl(uri, mode: LaunchMode.externalApplication));
    if (!opened) throw StateError('Could not open identity consent');
  }

  @override
  Widget build(BuildContext context) => BondeScaffold(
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
              onRetry: _busy ? null : () => _run(_refreshStatus),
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
                    label: _customer['bankStatus'] == 'REVIEW'
                        ? 'Verification needs review'
                        : _customer['bankStatus'] == 'READY'
                        ? 'Bank account verified'
                        : _provisioning
                        ? 'Verification processing'
                        : 'Verification required',
                    color: _customer['bankStatus'] == 'READY'
                        ? Brand.success
                        : Brand.warning,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _customer['bankStatus'] == 'REVIEW'
                        ? 'Your bank setup needs support review. Refresh to check for updates before trying again.'
                        : _customer['status'] == 'READY'
                        ? 'Your banking verification is complete.'
                        : _customer['bankStatus'] == 'READY'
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
                              _customer['bankStatus'] == 'REVIEW' ||
                              !_setupAvailable
                          ? null
                          : () => _run(_setup),
                      label: _customer['bankStatus'] == 'READY'
                          ? 'Complete card setup'
                          : 'Complete banking verification',
                    ),
                  if (_consentUrl != null &&
                      _customer['bankStatus'] == 'PROCESSING')
                    BondeButton.primary(
                      onPressed: _busy ? null : () => _run(_openConsent),
                      label: 'Continue Flutterwave consent',
                    ),
                  if (_provisioning)
                    const Text(
                      'Complete BVN consent on Flutterwave, then return here. We check your verification when you return. You can also tap Refresh status.',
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
  );
}

class _IdentityForm extends StatefulWidget {
  const _IdentityForm({
    required this.initialPhone,
    this.initialValues,
    this.banks = const [],
    this.needsBank = true,
  });
  final Map<String, dynamic>? initialValues;
  final bool needsBank;
  final List<Map<String, dynamic>> banks;
  final String initialPhone;
  @override
  State<_IdentityForm> createState() => _IdentityFormState();
}

class _IdentityFormState extends State<_IdentityForm> {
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
    if (date != null && mounted) {
      fields['dob']!.text =
          '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    }
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: MediaQuery.sizeOf(context).height * .9,
    child: Padding(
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
                decoration: const InputDecoration(labelText: 'Identity type'),
                initialValue: _type,
                items: [
                  const DropdownMenuItem(value: 'BVN', child: Text('BVN')),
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
                    autovalidateMode: AutovalidateMode.onUserInteraction,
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
                      floatingLabelBehavior: FloatingLabelBehavior.always,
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
                              icon: const Icon(Icons.calendar_month_outlined),
                              onPressed: _pickDate,
                            )
                          : null,
                      labelText: const {
                        'phone': 'Contact phone (+234...)',
                        'firstName': 'Legal first name',
                        'lastName': 'Legal last name',
                        'dob': 'Date of birth',
                        'identityNumber': 'BVN (11 digits)',
                        'accountNumber': 'Your existing bank account number',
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
                      if (field.key == 'dob' && !validBirthDate(value.trim())) {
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
              BondeButton.primary(
                onPressed: () {
                  if (_form.currentState!.validate()) {
                    Navigator.pop(context, <String, dynamic>{
                      for (final field in fields.entries)
                        field.key: field.value.text.trim(),
                      'identityType': _type,
                      if (widget.needsBank) 'consent': _consent,
                    });
                  }
                },
                label: 'Continue verification',
              ),
            ],
          ),
        ),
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

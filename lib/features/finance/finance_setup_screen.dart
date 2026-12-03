import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/di/di.dart';
import '../../core/errors/api_failure.dart';
import '../../core/network/api_client.dart';
import '../../core/state/finance_revision.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/bonde_button.dart';
import '../../core/widgets/bonde_page_skeleton.dart';
import '../../core/widgets/bonde_scaffold.dart';
import '../../core/widgets/bonde_status_chip.dart';
import '../../core/widgets/error_view.dart';
import '../wallet/presentation/widgets/wallet_widgets.dart';
import 'finance_confirmation.dart';
import 'finance_repository.dart';

Future<bool> ensureFinanceReady(BuildContext context) async {
  final repository = FinanceRepository(getIt<ApiClient>());
  final overview = await repository.overview();
  if ((overview['customer'] as Map<String, dynamic>?)?['status'] == 'READY') {
    return true;
  }
  if (!context.mounted) return false;
  await Navigator.of(
    context,
  ).push<void>(MaterialPageRoute(builder: (_) => const FinanceSetupScreen()));
  final updated = await repository.overview();
  return (updated['customer'] as Map<String, dynamic>?)?['status'] == 'READY';
}

class FinanceSetupScreen extends StatefulWidget {
  const FinanceSetupScreen({super.key, this.repository});
  final FinanceRepository? repository;
  @override
  State<FinanceSetupScreen> createState() => _FinanceSetupScreenState();
}

class _FinanceSetupScreenState extends State<FinanceSetupScreen> {
  late final _repo = widget.repository ?? FinanceRepository(getIt<ApiClient>());
  Map<String, dynamic>? _overview;
  Map<String, dynamic>? _pending;
  List<Map<String, dynamic>> _operations = [];
  bool _busy = false;
  String? _error;
  Map<String, dynamic> get _customer =>
      (_overview?['customer'] as Map<String, dynamic>?) ?? {};
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final overview = await _repo.overview();
      final operations = await _repo.list('operations');
      final pending = await _repo.pending();
      financeRevision.value++;
      if (mounted) {
        setState(() {
          _overview = overview;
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
      if (mounted) setState(() => _busy = false);
    }
  }

  bool get _provisioning =>
      _customer['bankStatus'] == 'PROCESSING' ||
      _customer['sudoStatus'] == 'PROCESSING';
  Future<void> _refreshStatus() async {
    if (_provisioning) await _repo.post('identity/reconcile', {});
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
      builder: (_) =>
          _IdentityForm(initialPhone: profile['phone'] as String? ?? ''),
    );
    if (data == null) return;
    final phone = data.remove('phone') as String;
    if (phone != profile['phone']) await _repo.updatePhone(phone);
    // Safe Haven verifies the bank identity before any Sudo cardholder is created.
    // The separate Bonde SMS verification flag is not changed by this flow.
    if (_customer['bankAccountId'] == null ||
        _customer['bankStatus'] != 'READY') {
      final identity = {
        'identityType': data['identityType'],
        'identityNumber': data['identityNumber'],
      };
      final verification = await _repo.post('identity/bank/initiate', identity);
      if (!mounted) return;
      final completed = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _BankIdentityOtpDialog(
          onVerify: (otp) async {
            await _repo.post('identity/bank/complete', {
              ...identity,
              'identityId': verification['identityId'],
              'otp': otp,
            });
          },
        ),
      );
      if (completed != true) return;
      await _load();
    }
    if (_customer['sudoStatus'] != 'READY') {
      await _repo.post('identity/cardholder', data);
    }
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
                    label: _customer['bankStatus'] == 'READY'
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
                    _customer['status'] == 'READY'
                        ? 'Your banking verification is complete.'
                        : _customer['bankStatus'] == 'READY'
                        ? 'Your Safe Haven bank account is ready. Complete card setup to issue cards.'
                        : 'Verify your identity with Safe Haven to receive bank deposits and issue cards.',
                  ),
                  const SizedBox(height: 20),
                  if (_customer['status'] != 'READY')
                    BondeButton.primary(
                      showProcessing: false,
                      onPressed:
                          _busy ||
                              _provisioning ||
                              (_overview!['capabilities']
                                      as Map<String, dynamic>)['configured'] !=
                                  true
                          ? null
                          : () => _run(_setup),
                      label: _customer['bankStatus'] == 'READY'
                          ? 'Complete card setup'
                          : 'Complete banking verification',
                    ),
                  if (_provisioning)
                    const Text(
                      'Setup is processing. Refresh status to recover the existing request before trying again.',
                    ),
                  if (_customer['bankAccountNumber'] != null)
                    ListTile(
                      title: const Text('Safe Haven MFB · NGN'),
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
  const _IdentityForm({required this.initialPhone});
  final String initialPhone;
  @override
  State<_IdentityForm> createState() => _IdentityFormState();
}

class _IdentityFormState extends State<_IdentityForm> {
  final _form = GlobalKey<FormState>();
  late final fields = {
    'phone': TextEditingController(text: widget.initialPhone),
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

  Future<void> _pickDate() async {
    final now = DateUtils.dateOnly(DateTime.now());
    final initial = DateTime.tryParse(fields['dob']!.text);
    final date = await showDatePicker(
      context: context,
      initialDate: initial != null && validBirthDate(fields['dob']!.text)
          ? initial
          : DateTime(now.year - 18, now.month, now.day),
      firstDate: DateTime(1900),
      lastDate: now,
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
                'Use the legal details registered with your bank. Safe Haven sends the identity code to the phone linked to your BVN or NIN. Separate SMS verification is not required.',
              ),
              const SizedBox(height: 20),
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(labelText: 'Identity type'),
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
                    keyboardType: field.key == 'phone'
                        ? TextInputType.phone
                        : [
                            'dob',
                            'identityNumber',
                            'postalCode',
                          ].contains(field.key)
                        ? TextInputType.number
                        : TextInputType.text,
                    inputFormatters: field.key == 'dob'
                        ? [BirthDateInputFormatter()]
                        : field.key == 'identityNumber'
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
                      hintText: field.key == 'dob' ? 'YYYY-MM-DD' : null,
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
                        'dob': 'Date of birth (YYYY-MM-DD)',
                        'identityNumber': 'Identity number',
                        'line1': 'Residential address',
                        'city': 'City',
                        'state': 'State',
                        'postalCode': 'Postal code',
                      }[field.key],
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Required';
                      }
                      if (field.key == 'dob' && !validBirthDate(value.trim())) {
                        return 'Enter a valid past date (YYYY-MM-DD)';
                      }
                      if (field.key == 'phone' &&
                          !RegExp(
                            r'^\+[1-9]\d{7,14}$',
                          ).hasMatch(value.trim())) {
                        return 'Use international format, for example +234...';
                      }
                      if (field.key == 'identityNumber' &&
                          !RegExp(r'^\d{11}$').hasMatch(value.trim())) {
                        return 'Enter the 11-digit BVN or NIN';
                      }
                      return null;
                    },
                  ),
                ),
              const SizedBox(height: 20),
              BondeButton.primary(
                onPressed: () {
                  if (_form.currentState!.validate()) {
                    Navigator.pop(context, <String, dynamic>{
                      for (final field in fields.entries)
                        field.key: field.value.text.trim(),
                      'identityType': _type,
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

class _BankIdentityOtpDialog extends StatefulWidget {
  const _BankIdentityOtpDialog({required this.onVerify});
  final Future<void> Function(String) onVerify;
  @override
  State<_BankIdentityOtpDialog> createState() => _BankIdentityOtpDialogState();
}

class _BankIdentityOtpDialogState extends State<_BankIdentityOtpDialog> {
  final _controller = TextEditingController();
  final _form = GlobalKey<FormState>();
  bool _busy = false;
  String? _error;
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onVerify(_controller.text.trim());
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error is ApiFailure
              ? error.message
              : 'Verification could not be completed. Please try again.';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: AlertDialog(
      title: const Text('Verify your bank identity'),
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Enter the code Safe Haven sent to the phone linked to your BVN or NIN.',
            ),
            TextFormField(
              controller: _controller,
              enabled: !_busy,
              obscureText: true,
              keyboardType: TextInputType.number,
              autocorrect: false,
              enableSuggestions: false,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(8),
              ],
              decoration: const InputDecoration(
                labelText: 'Safe Haven verification code',
              ),
              validator: (v) => RegExp(r'^\d{4,8}$').hasMatch(v?.trim() ?? '')
                  ? null
                  : 'Enter the 4–8 digit code',
            ),
            if (_error != null) ErrorView(message: _error!, compact: true),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        BondeButton.primary(
          expanded: false,
          isLoading: _busy,
          showProcessing: false,
          onPressed: _busy ? null : _verify,
          label: 'Verify',
        ),
      ],
    ),
  );
}

/// Formats a numeric date without allowing DateTime to silently normalize it.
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
  if (date == null || date.year < 1900 || date.isAfter(DateTime.now())) {
    return false;
  }
  return date.year == int.parse(value.substring(0, 4)) &&
      date.month == int.parse(value.substring(5, 7)) &&
      date.day == int.parse(value.substring(8));
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/di/di.dart';
import '../../core/errors/api_failure.dart';
import '../../core/network/api_client.dart';
import '../../core/state/finance_revision.dart';
import '../../core/widgets/bonde_scaffold.dart';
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

  @override
  Widget build(BuildContext context) => BondeScaffold(
    title: 'Banking & activity',
    body: RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (_error != null) Text(_error!),
          if (_overview == null)
            const Center(child: CircularProgressIndicator())
          else ...[
            Text(
              _customer['status'] == 'READY'
                  ? 'Your banking verification is complete.'
                  : 'Verify your identity to receive bank deposits and issue cards.',
            ),
            if (_customer['status'] != 'READY')
              FilledButton(
                onPressed:
                    _busy ||
                        (_overview!['capabilities']
                                as Map<String, dynamic>)['configured'] !=
                            true
                    ? null
                    : () => _run(_setup),
                child: const Text('Complete banking verification'),
              ),
            if (_customer['bankAccountNumber'] != null)
              ListTile(
                title: const Text('Safe Haven MFB · NGN'),
                subtitle: Text(
                  '${_customer['bankAccountName']}\n${_customer['bankAccountNumber']}',
                ),
              ),
            const Text('USD cards and conversion are currently unavailable.'),
            if (_pending != null)
              FilledButton(
                onPressed: _busy ? null : () => _run(_recover),
                child: const Text('Recover pending action'),
              ),
            const SizedBox(height: 20),
            const Text('Recent financial actions'),
            for (final operation in _operations)
              ListTile(
                title: Text('${operation['kind']} · ${operation['status']}'),
                subtitle: Text(
                  '${operation['amount']} ${operation['currency']} · Fee ${operation['fee']}\n${operation['id']}',
                ),
              ),
            TextButton(
              onPressed: _busy ? null : _load,
              child: const Text('Refresh status'),
            ),
          ],
        ],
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

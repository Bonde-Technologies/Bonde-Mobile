import 'package:flutter/material.dart';
import '../../../core/di/di.dart';
import '../../../core/network/api_client.dart';
import '../../finance/finance_confirmation.dart';
import '../../finance/finance_repository.dart';
import 'profile_widgets.dart';

/// Approval controls use the same passcode and durable commands as payments.
class ApprovalSettingsScreen extends StatefulWidget {
  const ApprovalSettingsScreen({super.key, this.finance});
  final FinanceRepository? finance;

  @override
  State<ApprovalSettingsScreen> createState() => _ApprovalSettingsScreenState();
}

class _ApprovalSettingsScreenState extends State<ApprovalSettingsScreen> {
  late final _finance = widget.finance ?? FinanceRepository(getIt<ApiClient>());
  bool _busy = false;

  Future<void> _save(
    String type,
    bool active,
    String value,
    Future<void> Function() refresh,
  ) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final passcode = await profileNavigate(
        context,
        () => confirmFinance(
          context,
          reason: 'Enter your passcode to change purchase approval rules',
        ),
      );
      if (passcode == null || !mounted) return;
      final owner = profileAction;
      if (owner == null || !owner.active) return;
      _finance.bindHandoff(
        FinanceRequestScope(
          cancel: owner.cancel,
          isActive: () => owner.active,
          owner: owner.account!,
        ),
      );
      final result = await _finance.execute({
        'kind': 'THRESHOLDS',
        'currency': 'NGN',
        'amount': '0.00',
        'fee': '0.00',
        'thresholdType': type,
        'thresholdActive': active,
        'thresholdValue': value,
      }, passcode);
      if (result['status'] != 'SUCCEEDED') {
        throw const FormatException(
          'Your approval setting is still processing. Refresh before retrying.',
        );
      }
      await refresh();
      if (mounted) profileMessage(context, 'Purchase approval rules updated.');
    } catch (error) {
      if (mounted) profileMessage(context, profileError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: ProfilePage(
      title: 'Purchase approvals',
      load: (repository) => repository.get('/thresholds?pageSize=100'),
      builder: (context, data, repository, refresh) {
        final rows = (data['items'] as List? ?? [])
            .cast<Map<String, dynamic>>();
        Map<String, dynamic> setting(String type) => rows.firstWhere(
          (row) => row['thresholdType'] == type,
          orElse: () => <String, dynamic>{},
        );
        final large = setting('LARGE_AMOUNT');
        final first = setting('FIRST_TIME');
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const ProfileNotice(
              'A purchase needing approval is declined first. Approving it allows one matching merchant retry within five minutes. It does not charge your wallet.',
              title: 'Review before spending',
            ),
            ProfileGroup(
              title: 'Card purchases',
              children: [
                ProfileTile(
                  'Large purchases',
                  subtitle:
                      'Require approval above your chosen amount, including provider fees',
                  trailing: ProfileSwitch(
                    value: large['isActive'] == true,
                    onChanged: _busy
                        ? null
                        : (enabled) async {
                            if (enabled) {
                              await _editAmount(large, refresh);
                            } else {
                              await _save(
                                'LARGE_AMOUNT',
                                false,
                                '${large['thresholdValue'] ?? '5000.00'}',
                                refresh,
                              );
                            }
                          },
                  ),
                ),
                ProfileTile(
                  'Approval amount',
                  value: '${large['thresholdValue'] ?? '5000.00'}',
                  subtitle: 'Amount in the purchase currency',
                  onTap: _busy ? null : () => _editAmount(large, refresh),
                ),
                ProfileTile(
                  'First purchase at a merchant',
                  subtitle:
                      'Require approval when this merchant has no previously accepted purchase',
                  trailing: ProfileSwitch(
                    value: first['isActive'] == true,
                    onChanged: _busy
                        ? null
                        : (enabled) => _save(
                            'FIRST_TIME',
                            enabled,
                            '${first['thresholdValue'] ?? '0.00'}',
                            refresh,
                          ),
                  ),
                ),
              ],
            ),
            const ProfileCopy(
              'Card restrictions and available funds still apply after approval. Changes require your transaction passcode.',
            ),
          ],
        );
      },
    ),
  );

  Future<void> _editAmount(
    Map<String, dynamic> current,
    Future<void> Function() refresh,
  ) async {
    final value = await profileNavigate(
      context,
      () => showDialog<String>(
        context: context,
        builder: (_) => _ApprovalAmountDialog(
          initial: '${current['thresholdValue'] ?? '5000.00'}',
        ),
      ),
    );
    if (value != null && mounted) {
      await _save('LARGE_AMOUNT', true, value, refresh);
    }
  }
}

class _ApprovalAmountDialog extends StatefulWidget {
  const _ApprovalAmountDialog({required this.initial});
  final String initial;
  @override
  State<_ApprovalAmountDialog> createState() => _ApprovalAmountDialogState();
}

class _ApprovalAmountDialogState extends State<_ApprovalAmountDialog> {
  late final _controller = TextEditingController(text: widget.initial);
  String? _error;
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _controller.text.trim();
    if (!RegExp(r'^\d{1,12}(\.\d{1,2})?$').hasMatch(value) ||
        !RegExp(r'[1-9]').hasMatch(value)) {
      setState(
        () => _error = 'Enter a positive amount with up to two decimal places.',
      );
      return;
    }
    final parts = value.split('.');
    Navigator.pop(
      context,
      '${parts.first}.${(parts.length == 1 ? '' : parts.last).padRight(2, '0')}',
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Large purchase approval'),
    content: TextField(
      controller: _controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: 'Require approval above',
        errorText: _error,
        errorMaxLines: 3,
      ),
      onSubmitted: (_) => _submit(),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      TextButton(onPressed: _submit, child: const Text('Continue')),
    ],
  );
}

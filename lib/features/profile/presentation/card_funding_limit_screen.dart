import 'package:flutter/material.dart';
import '../../../core/di/di.dart';
import '../../../core/network/api_client.dart';
import '../../finance/finance_confirmation.dart';
import '../../finance/finance_repository.dart';
import 'profile_widgets.dart';

class CardFundingLimitScreen extends StatefulWidget {
  const CardFundingLimitScreen({super.key, this.finance});
  final FinanceRepository? finance;

  @override
  State<CardFundingLimitScreen> createState() => _CardFundingLimitScreenState();
}

class _CardFundingLimitScreenState extends State<CardFundingLimitScreen> {
  late final _finance = widget.finance ?? FinanceRepository(getIt<ApiClient>());
  bool _busy = false;

  Future<void> _edit(String? current, Future<void> Function() refresh) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final value = await profileNavigate(
        context,
        () => showDialog<String>(
          context: context,
          builder: (_) => _LimitDialog(initial: current ?? ''),
        ),
      );
      if (value == null || !mounted) return;
      final passcode = await profileNavigate(
        context,
        () => confirmFinance(
          context,
          reason: 'Enter your passcode to change your card balance limit',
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
        'kind': 'FUNDING_LIMIT',
        'currency': 'NGN',
        'amount': '0.00',
        'fee': '0.00',
        'fundingLimit': value,
      }, passcode);
      if (result['status'] != 'SUCCEEDED') {
        throw const FormatException(
          'Your limit is still processing. Refresh before retrying.',
        );
      }
      await refresh();
      if (mounted) profileMessage(context, 'Card balance limit updated.');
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
      title: 'Card balance limit',
      load: (repository) => repository.get('/finance/card-funding-limit'),
      builder: (context, data, repository, refresh) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ProfileCopy(
            'Set one maximum balance for each of your virtual cards. Every card gets its own full limit.',
          ),
          ProfileGroup(
            title: 'All virtual cards',
            children: [
              ProfileTile(
                'Maximum balance per card',
                iconData: Icons.credit_card_outlined,
                value: data['limit'] == null
                    ? 'Not set'
                    : 'NGN ${data['limit']}',
                subtitle: 'Change this amount whenever you need to',
                onTap: _busy
                    ? null
                    : () => _edit(data['limit'] as String?, refresh),
              ),
            ],
          ),
          const ProfileNotice(
            'If your limit is NGN 50,000 and a card holds NGN 40,000, you can add up to NGN 10,000. Pending purchases count toward the balance.',
          ),
          const ProfileCopy(
            'Lowering the limit leaves existing funds in place. New funding must keep each card within the limit. Set 0 to block new funding. Changes require your transaction passcode.',
          ),
        ],
      ),
    ),
  );
}

class _LimitDialog extends StatefulWidget {
  const _LimitDialog({required this.initial});
  final String initial;
  @override
  State<_LimitDialog> createState() => _LimitDialogState();
}

class _LimitDialogState extends State<_LimitDialog> {
  late final _controller = TextEditingController(text: widget.initial);
  String? _error;
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _controller.text.trim();
    if (!RegExp(r'^\d{1,12}(\.\d{1,2})?$').hasMatch(value)) {
      setState(
        () => _error =
            'Enter zero or a positive amount with up to two decimal places.',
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
    title: const Text('Maximum balance per card'),
    content: TextField(
      controller: _controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: 'Amount in NGN',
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

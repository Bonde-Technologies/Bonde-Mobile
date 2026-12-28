import 'package:flutter/material.dart';

import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/features/cards/data/card_models.dart';
import 'package:bonde/features/cards/data/cards_repository.dart';
import 'package:bonde/features/cards/presentation/cards_action_owner.dart';
import 'package:bonde/features/cards/presentation/widgets/cards_design.dart';

/// A candidate is never bound by a checkout attempt alone.
class MerchantSetupScreen extends StatefulWidget {
  const MerchantSetupScreen({super.key, required this.card});
  final CardDto card;
  @override
  State<MerchantSetupScreen> createState() => _MerchantSetupScreenState();
}

class _MerchantSetupScreenState extends State<MerchantSetupScreen> {
  final _label = TextEditingController();
  final _repository = getIt<CardsRepository>();
  Map<String, dynamic>? _enrollment;
  late CardDto _card = widget.card;
  bool _busy = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final lease = CardsSessionLease(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final card = await _repository.get(_card.id);
      if (!lease.active) return;
      final enrollment = await _repository.enrollment(_card.id);
      if (lease.active) {
        setState(() {
          _card = card;
          _enrollment = enrollment;
        });
      }
    } catch (error) {
      if (lease.active) {
        setState(
          () => _error = error is ApiFailure
              ? error.message
              : 'Could not load merchant setup.',
        );
      }
    } finally {
      if (lease.active) setState(() => _busy = false);
    }
  }

  Future<void> _submit({Map<String, dynamic>? candidate}) async {
    if (_busy) return;
    if (candidate == null && _label.text.trim().isEmpty) {
      setState(() => _error = 'Enter the intended merchant.');
      return;
    }
    final owner = CardsActionOwner(context);
    if (!owner.active) {
      owner.dispose();
      return;
    }
    setState(() => _busy = true);
    try {
      final passcode = await confirmOwnedCardAction(context, owner);
      if (!owner.active || passcode == null) return;
      if (candidate != null) {
        final expiry = DateTime.tryParse('${_enrollment?['expiresAt']}');
        if (_enrollment?['status'] != 'PENDING' ||
            expiry == null ||
            !expiry.isAfter(DateTime.now())) {
          setState(
            () => _error =
                'This setup window has expired. Refresh before confirming a merchant.',
          );
          return;
        }
      }
      setState(() {
        _busy = true;
        _error = null;
      });
      try {
        await withCardAction(
          owner,
          () => _repository.command(
            candidate == null ? 'MERCHANT_ENROLL' : 'MERCHANT_BIND',
            passcode,
            cardId: _card.id,
            currency: _card.currency,
            rulesVersion: candidate == null
                ? _card.rulesVersion
                : _enrollment!['rulesVersion'] as int,
            merchantLabel: candidate == null ? _label.text.trim() : null,
            enrollmentId: candidate == null
                ? null
                : _enrollment!['id'] as String,
            candidateId: candidate?['id'] as String?,
          ),
        );
        if (owner.active) await _refresh();
      } catch (error) {
        if (owner.active) {
          setState(
            () => _error = error is ApiFailure
                ? error.message
                : 'Could not confirm merchant. Refresh before retrying.',
          );
        }
      } finally {
        if (mounted) setState(() => _busy = false);
      }
    } finally {
      owner.dispose();
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final enrollment = _enrollment;
    final pending =
        enrollment?['status'] == 'PENDING' &&
        (DateTime.tryParse(
              '${enrollment?['expiresAt']}',
            )?.isAfter(DateTime.now()) ??
            false);
    final candidates = (enrollment?['candidates'] as List? ?? [])
        .cast<Map<String, dynamic>>();
    final blocked =
        _card.isRetired ||
        _card.isExpired ||
        _card.status == CardStatus.cancelled ||
        _card.effectiveStatus == 'REVIEW';
    return CardsScaffold(
      title: 'Merchant setup',
      actions: [
        IconButton(
          onPressed: _busy ? null : _refresh,
          icon: const Icon(Icons.refresh),
        ),
      ],
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Start a 10-minute setup window, then attempt checkout at your intended merchant. That attempt will be declined. Refresh here and confirm the actual merchant identity before retrying checkout.',
          ),
          const SizedBox(height: 12),
          const Text(
            'A matching name alone is insufficient. Review the descriptor and country carefully. Confirming a merchant does not approve a purchase or bypass your spending limits.',
          ),
          if (_busy) const LinearProgressIndicator(),
          if (_error != null)
            Text(_error!, style: const TextStyle(color: Colors.red)),
          if (blocked)
            const Text(
              'This card is unavailable for merchant setup. Review its controls and lifecycle status.',
            ),
          if (!blocked) ...[
            TextField(
              controller: _label,
              enabled: !_busy,
              maxLength: 100,
              decoration: const InputDecoration(labelText: 'Intended merchant'),
            ),
            FilledButton(
              onPressed: _busy ? null : () => _submit(),
              child: const Text('Start new setup window'),
            ),
          ],
          if (enrollment != null)
            Text(
              'Setup: ${enrollment['status']}\n${enrollment['label'] ?? ''}\n${enrollment['expiresAt'] ?? ''}',
            ),
          if (pending && candidates.isEmpty)
            const Text(
              'Waiting for a declined checkout attempt. Refresh after checkout.',
            ),
          if (enrollment?['status'] == 'BOUND')
            const Text(
              'Merchant confirmed. You can retry checkout. Other card rules and purchase approvals still apply.',
            ),
          for (final candidate in candidates)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${candidate['label']} · ${candidate['country']}'),
                    Text('Provider descriptor: ${candidate['descriptor']}'),
                    Text(
                      '${candidate['amount']} ${candidate['currency']} · ${candidate['requestType']}',
                    ),
                    FilledButton(
                      onPressed: _busy || !pending || blocked
                          ? null
                          : () => _submit(candidate: candidate),
                      child: const Text('Confirm this merchant with passcode'),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

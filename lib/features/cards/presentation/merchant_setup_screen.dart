import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/di/di.dart';
import '../../../core/errors/api_failure.dart';
import '../../../core/theme/app_palette.dart';
import '../data/card_models.dart';
import '../data/cards_repository.dart';
import 'cards_action_owner.dart';
import 'widgets/cards_design.dart';

/// A candidate is never bound by a checkout attempt alone.
class MerchantSetupScreen extends StatefulWidget {
  const MerchantSetupScreen({super.key, required this.card, this.openingLease});
  final CardDto card;
  // Capture before pushing so a queued destination cannot adopt another session.
  final CardsSessionLease? openingLease;
  @override
  State<MerchantSetupScreen> createState() => _MerchantSetupScreenState();
}

class _MerchantSetupScreenState extends State<MerchantSetupScreen> {
  static const _actionText = TextStyle(
    fontFamily: 'Geist',
    fontFamilyFallback: ['Inter'],
    fontSize: 14,
    fontWeight: FontWeight.w600,
  );
  final _label = TextEditingController();
  final _repository = getIt<CardsRepository>();
  Map<String, dynamic>? _enrollment;
  late CardDto _card = widget.card;
  late final CardsSessionLease _lease;
  StreamSubscription<dynamic>? _sessionChanges;
  Timer? _clock;
  bool _busy = false, _loaded = false, _retired = false;
  String? _error, _labelError;
  final _reviewed = <String>{};
  bool get _owned => mounted && !_retired && _lease.active;
  bool get _blocked =>
      _card.isRetired ||
      _card.isExpired ||
      _card.status == CardStatus.cancelled ||
      _card.effectiveStatus == 'REVIEW';
  DateTime? get _expiry => DateTime.tryParse('${_enrollment?['expiresAt']}');
  bool get _pending =>
      _enrollment?['status'] == 'PENDING' &&
      (_expiry?.isAfter(DateTime.now()) ?? false);
  @override
  void initState() {
    super.initState();
    _lease = widget.openingLease ?? CardsSessionLease(context);
    _retired = !_lease.active;
    _sessionChanges = _lease.changes?.listen((_) {
      if (!_lease.active && !_retired && mounted) {
        setState(() {
          _retired = true;
          _enrollment = null;
          _label.clear();
          _reviewed.clear();
        });
      }
    });
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted &&
          _owned &&
          _enrollment?['status'] == 'PENDING' &&
          !_pending) {
        setState(() {
          _enrollment = {..._enrollment!, 'status': 'EXPIRED'};
          _reviewed.clear();
        });
      }
    });
    if (_owned) _refresh();
  }

  @override
  void dispose() {
    _clock?.cancel();
    _sessionChanges?.cancel();
    _label.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (!_owned || _busy) return;
    setState(() {
      _busy = true;
      _loaded = false;
      _enrollment = null;
      _reviewed.clear();
      _error = null;
    });
    try {
      final card = await _repository.get(_card.id);
      if (!_owned) return;
      final enrollment = await _repository.enrollment(_card.id);
      if (_owned) {
        setState(() {
          _card = card;
          _enrollment = enrollment;
          _loaded = true;
          if (_label.text.isEmpty) _label.text = '${enrollment['label'] ?? ''}';
        });
      }
    } catch (error) {
      if (_owned) {
        setState(
          () => _error = error is ApiFailure
              ? error.message
              : 'Could not load merchant setup. Refresh to try again.',
        );
      }
    } finally {
      if (_owned) setState(() => _busy = false);
    }
  }

  bool _validCandidate(Map<String, dynamic> candidate) =>
      candidate['id'] is String &&
      (candidate['id'] as String).isNotEmpty &&
      _enrollment?['id'] is String &&
      _enrollment?['rulesVersion'] is int &&
      _enrollment?['rulesVersion'] == _card.rulesVersion;

  Future<void> _submit({Map<String, dynamic>? candidate}) async {
    if (_busy || !_owned || !_loaded || _blocked) return;
    final label = _label.text.trim();
    if (candidate == null && (label.isEmpty || label.length > 100)) {
      setState(
        () => _labelError = 'Enter a merchant name of 1–100 characters.',
      );
      return;
    }
    if (candidate != null &&
        (!_pending ||
            !_validCandidate(candidate) ||
            !_reviewed.contains(candidate['id']))) {
      return;
    }
    final enrollment = _enrollment;
    final owner = CardsActionOwner(context);
    if (!owner.active) {
      owner.dispose();
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _labelError = null;
    });
    var dispatched = false;
    try {
      final passcode = await confirmOwnedCardAction(
        context,
        owner,
        reason: candidate == null
            ? 'Start merchant setup with your passcode'
            : 'Confirm the reviewed merchant with your passcode',
      );
      if (!owner.active || !_owned || passcode == null) return;
      if (_blocked) {
        setState(
          () => _error =
              'This card is no longer available. Refresh before taking another action.',
        );
        return;
      }
      if (candidate != null &&
          (!_pending ||
              !_validCandidate(candidate) ||
              !identical(enrollment, _enrollment))) {
        setState(
          () => _error =
              'This setup window has expired or changed. Refresh before confirming a merchant.',
        );
        return;
      }
      dispatched = true;
      setState(() {
        _loaded = false;
        _reviewed.clear();
      });
      await withCardAction(
        owner,
        () => _repository.command(
          candidate == null ? 'MERCHANT_ENROLL' : 'MERCHANT_BIND',
          passcode,
          cardId: _card.id,
          currency: _card.currency,
          rulesVersion: candidate == null
              ? _card.rulesVersion
              : enrollment!['rulesVersion'] as int,
          merchantLabel: candidate == null ? label : null,
          enrollmentId: candidate == null ? null : enrollment!['id'] as String,
          candidateId: candidate?['id'] as String?,
        ),
      );
      if (owner.active && _owned) {
        setState(() => _busy = false);
        await _refresh();
      }
    } catch (error) {
      if (owner.active && _owned) {
        setState(() {
          // A transport error can follow an accepted command. Never replay blindly.
          if (dispatched) {
            _loaded = false;
            _enrollment = null;
            _reviewed.clear();
          }
          _error =
              '${error is ApiFailure ? error.message : 'Could not complete merchant setup.'} Refresh to check the latest status before retrying.';
        });
      }
    } finally {
      owner.dispose();
      if (_owned) {
        setState(() {
          _busy = false;
          if (dispatched && !_loaded && _error == null) {
            _enrollment = null;
            _error =
                'Refresh to check whether this merchant action completed before trying again.';
          }
        });
      }
    }
  }

  Widget _panel(String title, List<Widget> children, {IconData? icon}) =>
      Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF1B1B1D),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF303033)),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (icon != null) ...[
                Icon(icon, color: Brand.primary),
                const SizedBox(height: 12),
              ],
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              ...children,
            ],
          ),
        ),
      );
  Widget _fact(String title, Object? value) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 12, color: Brand.onSurfaceVariant),
        ),
        const SizedBox(height: 4),
        Text(
          value == null || '$value'.trim().isEmpty
              ? 'Not supplied by provider'
              : '$value',
        ),
      ],
    ),
  );
  @override
  Widget build(BuildContext context) {
    if (!_owned) {
      return CardsScaffold(
        title: 'Merchant setup',
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _panel('Reopen this card', [
              const Text(
                'Your session changed. Return to Cards and open merchant setup again.',
              ),
            ], icon: Icons.lock_outline),
          ],
        ),
      );
    }
    final enrollment = _enrollment;
    final status = enrollment?['status'];
    final pending = _pending;
    final expired = status == 'EXPIRED' || (status == 'PENDING' && !pending);
    final candidates = (enrollment?['candidates'] as List? ?? [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final known = const [
      'NONE',
      'PENDING',
      'EXPIRED',
      'BOUND',
    ].contains(status);
    return CardsScaffold(
      title: 'Merchant setup',
      actions: [
        IconButton(
          tooltip: 'Refresh merchant setup',
          onPressed: _busy ? null : _refresh,
          icon: const Icon(Icons.refresh),
        ),
      ],
      body: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Confirm where your card can be used',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(
            '${_card.nickname ?? 'Merchant card'} · •••• ${_card.cardNumberLast4}',
          ),
          const SizedBox(height: 20),
          if (_busy) ...[
            const LinearProgressIndicator(
              semanticsLabel: 'Loading merchant setup',
            ),
            const SizedBox(height: 16),
          ],
          if (_error != null)
            _panel('Check the latest status', [
              Text(_error!),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _busy ? null : _refresh,
                child: const Text('Refresh status', style: _actionText),
              ),
            ], icon: Icons.info_outline),
          if (_blocked)
            _panel('Card unavailable', [
              const Text(
                'This card is unavailable for merchant setup. Return to Card Details to review its controls and lifecycle status.',
              ),
            ], icon: Icons.lock_outline),
          if (_loaded && !_blocked && !known)
            _panel('Status unavailable', [
              const Text(
                'This setup status is not supported. Refresh before taking another action.',
              ),
            ], icon: Icons.info_outline),
          if (_loaded && !_blocked && known) ...[
            if (pending)
              _panel(
                candidates.isEmpty
                    ? 'Waiting for merchant evidence'
                    : 'Review observed merchants',
                [
                  _fact('Intended merchant', enrollment?['label']),
                  if (_expiry != null)
                    _fact(
                      'Setup window ends (your local time)',
                      DateFormat(
                        'd MMM y, HH:mm:ss',
                      ).format(_expiry!.toLocal()),
                    ),
                  Text(
                    candidates.isEmpty
                        ? 'Attempt checkout at your intended merchant. That attempt will be declined. Return here and refresh to review the merchant identity.'
                        : 'Choose only the merchant from your intended checkout. A matching name alone is insufficient. Review the descriptor and country carefully.',
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: _busy ? null : _refresh,
                    child: const Text(
                      'Refresh merchant evidence',
                      style: _actionText,
                    ),
                  ),
                ],
                icon: Icons.storefront_outlined,
              ),
            if (expired)
              _panel('Setup window expired', [
                const Text(
                  'This 10-minute window has ended. Old evidence cannot be confirmed. Start a new window, attempt checkout again, then refresh.',
                ),
              ], icon: Icons.schedule),
            if (status == 'BOUND')
              _panel('Merchant confirmed', [
                _fact('Intended merchant', enrollment?['label']),
                const Text(
                  'You can retry checkout. Other card rules and purchase approvals still apply. This confirmation does not approve a payment.',
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  child: const Text('Back to Card Details', style: _actionText),
                ),
              ], icon: Icons.check_circle_outline),
            if (pending)
              for (final candidate in candidates)
                _panel('${candidate['label'] ?? 'Observed merchant'}', [
                  _fact('Country', candidate['country']),
                  _fact('Provider descriptor', candidate['descriptor']),
                  _fact(
                    'Declined checkout amount',
                    '${candidate['amount'] ?? 'Not supplied'} ${candidate['currency'] ?? ''}',
                  ),
                  _fact('Request type', candidate['requestType']),
                  if (!_validCandidate(candidate))
                    const Text(
                      'This evidence is no longer current. Refresh before confirming.',
                    ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: const Text(
                      'I reviewed this merchant identity and recognize my checkout.',
                    ),
                    value: _reviewed.contains(candidate['id']),
                    onChanged: _busy || !_validCandidate(candidate)
                        ? null
                        : (value) => setState(() {
                            if (value == true) {
                              _reviewed.add(candidate['id'] as String);
                            } else {
                              _reviewed.remove(candidate['id']);
                            }
                          }),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed:
                          _busy ||
                              !_validCandidate(candidate) ||
                              !_reviewed.contains(candidate['id'])
                          ? null
                          : () => _submit(candidate: candidate),
                      child: const Text(
                        'Confirm merchant with passcode',
                        style: _actionText,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ]),
            _panel(
              pending
                  ? 'Replace setup window'
                  : status == 'BOUND'
                  ? 'Set up another merchant'
                  : 'Start merchant setup',
              [
                Text(
                  pending
                      ? 'Starting again replaces this window and its evidence.'
                      : 'Start a 10-minute window, attempt checkout, then review and explicitly confirm the observed merchant.',
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _label,
                  enabled: !_busy,
                  maxLength: 100,
                  textCapitalization: TextCapitalization.words,
                  onChanged: (_) {
                    if (_labelError != null) {
                      setState(() => _labelError = null);
                    }
                  },
                  decoration: InputDecoration(
                    errorText: _labelError,
                    errorMaxLines: 3,
                    labelText: 'Intended merchant',
                    hintText: 'Enter the merchant name',
                    filled: true,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _busy ? null : () => _submit(),
                    child: Text(
                      pending
                          ? 'Replace window with passcode'
                          : 'Start setup with passcode',
                      style: _actionText,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const Text(
            'Entering a name does not authorize a merchant. Confirming an identity does not approve a purchase or bypass spending limits.',
            style: TextStyle(color: Brand.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

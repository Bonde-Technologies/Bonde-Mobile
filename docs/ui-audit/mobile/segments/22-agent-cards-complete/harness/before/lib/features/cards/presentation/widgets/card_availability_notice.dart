import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import '../../data/card_access.dart';
import 'create_card_controls.dart';

class CardAvailabilityNotice extends StatelessWidget {
  const CardAvailabilityNotice({
    super.key,
    required this.status,
    required this.cardId,
    required this.onReturn,
  });
  final CardAvailability status;
  final String cardId;
  final VoidCallback onReturn;
  String get title => switch (status.reason) {
    'CONTROL_REVIEW' => 'Your card controls need review',
    'RETIRED' || 'CLOSED' => 'Your card is permanently destroyed',
    'MERCHANT_SETUP' => 'Confirm your merchant before spending',
    'USAGE_RESERVED' => 'Pending purchases reserve the remaining uses',
    'EXPIRED' => 'Your card has expired',
    'USAGE_LIMIT' => 'Your card’s usage limit is reached',
    'TRANSACTION_LIMIT' => 'This purchase exceeds your card’s limit',
    _ => 'Your monthly card budget is reached',
  };
  String get description => switch (status.reason) {
    'CONTROL_REVIEW' =>
      'Purchases and reactivation are blocked because the saved controls are incomplete. Review the card rules before spending.',
    'RETIRED' || 'CLOSED' =>
      'Purchases and reactivation are blocked. Funds return after pending purchases resolve. History remains available.',
    'MERCHANT_SETUP' =>
      'Use merchant setup on this card to review an identity captured from a declined checkout.',
    'USAGE_RESERVED' =>
      'Wait for the pending purchases to settle or reverse. Funding does not add more uses.',
    'EXPIRED' =>
      'Your card history remains available. You can create a replacement card if your plan has capacity.',
    'USAGE_LIMIT' =>
      'This card has used its allowed successful transactions. Your card and transaction history remain available.',
    'TRANSACTION_LIMIT' =>
      'Review this card’s per-transaction spending limit or choose another card. Your existing card and history remain available.',
    _ =>
      'You can review the card’s budget rules or wait until the next UTC calendar month. Funding alone does not reset the budget.',
  };
  Future<void> _open(BuildContext context) async {
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Brand.surfaceContainer,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .8,
        maxWidth: BondeMetrics.maxContentWidth,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(context.dsR(28)),
        ),
      ),
      builder: (context) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(context.dsW(20)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: CreateCardSheetCloseButton(),
              ),
              SizedBox(height: context.dsH(24)),
              Text(
                title,
                style: TextStyle(
                  fontSize: context.dsSp(24),
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: context.dsH(16)),
              Text(
                description,
                style: TextStyle(
                  fontSize: context.dsSp(14),
                  height: 1.5,
                  color: Brand.onSurfaceVariant,
                ),
              ),
              SizedBox(height: context.dsH(16)),
              TextButton(
                onPressed: () => Navigator.pop(context, 'history'),
                child: const Text('Card history'),
              ),
              SizedBox(height: context.dsH(16)),
              BondeButton.primary(
                borderRadius: 28,
                label:
                    status.reason == 'BUDGET_LIMIT' ||
                        status.reason == 'TRANSACTION_LIMIT' ||
                        status.reason == 'CONTROL_REVIEW'
                    ? 'Review card rules'
                    : 'Create a new card',
                onPressed: () => Navigator.pop(context, 'continue'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!context.mounted || result == null) return;
    await context.push(
      result == 'history'
          ? AppRoutes.cardHistory.withArg(cardId)
          : status.reason == 'BUDGET_LIMIT' ||
                status.reason == 'TRANSACTION_LIMIT' ||
                status.reason == 'CONTROL_REVIEW'
          ? AppRoutes.editCardRules.withArg(cardId)
          : AppRoutes.createCard,
    );
    if (context.mounted) onReturn();
  }

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(context.dsW(16)),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(context.dsR(16)),
      color: Brand.primary.withValues(alpha: .08),
      border: Border.all(color: Brand.primary.withValues(alpha: .25)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: context.dsSp(14),
            fontWeight: FontWeight.w600,
          ),
        ),
        TextButton(
          onPressed: () => _open(context),
          child: const Text('View options'),
        ),
      ],
    ),
  );
}

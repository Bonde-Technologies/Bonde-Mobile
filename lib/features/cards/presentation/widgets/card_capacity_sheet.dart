import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/bonde_button.dart';
import '../../../../core/widgets/bonde_detail_row.dart';
import '../../data/card_access.dart';
import 'cards_design.dart';
import 'create_card_controls.dart';

enum CardCapacityAction { cards, history, premium }

Future<CardCapacityAction?> showCardCapacitySheet(
  BuildContext context,
  CardCreationAccess access,
) => showModalBottomSheet<CardCapacityAction>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: const Color(0xFF1B1B1D),
  constraints: BoxConstraints(
    maxHeight: MediaQuery.sizeOf(context).height * .8,
    maxWidth: BondeMetrics.maxContentWidth,
  ),
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(context.dsR(28))),
  ),
  builder: (_) => CardsDesign(child: CardCapacitySheet(access: access)),
);

class CardCapacitySheet extends StatelessWidget {
  const CardCapacitySheet({super.key, required this.access});
  final CardCreationAccess access;
  @override
  Widget build(BuildContext context) {
    final retained = access.retained;
    final premium = access.plan == 'PREMIUM';
    final count = access.totalActive;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          context.dsW(16),
          context.dsH(12),
          context.dsW(16),
          18.0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Align(
              alignment: Alignment.centerLeft,
              child: CreateCardSheetCloseButton(),
            ),
            SizedBox(height: context.dsH(32)),
            Text(
              retained
                  ? 'Your $count active ${count == 1 ? 'card is' : 'cards are'} retained'
                  : 'Your active-card limit is reached',
              style: const TextStyle(
                fontFamilyFallback: ['Inter'],
                fontSize: 20.0,
                height: 1.3,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 18.0),
            _panel(
              context,
              warning: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    retained
                        ? 'New card creation is paused'
                        : premium
                        ? 'Your Premium limit of 15 active cards is reached'
                        : 'You can’t create another ${access.canCreateStandard
                              ? 'rule-based card'
                              : access.canCreateRuleBased
                              ? 'Standard Card'
                              : 'card'} on Free',
                    style: TextStyle(
                      fontFamilyFallback: const ['Inter'],
                      fontSize: context.dsSp(14),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: context.dsH(8)),
                  Text(
                    retained && access.subscriptionExpired
                        ? 'You’re now on Free. None of your existing cards were deleted or automatically deactivated.'
                        : 'You have ${access.standardActive} active Standard ${access.standardActive == 1 ? 'Card' : 'Cards'} and ${access.ruleBasedActive} active rule-based cards. Your existing cards are still available.',
                    style: const TextStyle(
                      fontFamilyFallback: ['Inter'],
                      fontSize: 12.0,
                      color: Brand.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: context.dsH(20)),
            _panel(
              context,
              child: Column(
                children: [
                  if (premium)
                    BondeDetailRow(
                      label: 'Active cards',
                      value: '${access.totalActive} of 15',
                      fontSize: 14,
                    ),
                  if (!premium)
                    BondeDetailRow(
                      label: 'Standard Card',
                      value: retained
                          ? '${access.standardActive} active'
                          : '${access.standardActive} of ${access.standardLimit}',
                      fontSize: 14,
                    ),
                  if (!premium)
                    BondeDetailRow(
                      label: 'Rule-based cards',
                      value: retained
                          ? '${access.ruleBasedActive} active'
                          : '${access.ruleBasedActive} of ${access.ruleBasedLimit}',
                      fontSize: 14,
                    ),
                  const Divider(color: Color(0xFF2C2C2E)),
                  SizedBox(height: context.dsH(8)),
                  const Text(
                    'Manage, freeze/unfreeze and fund your existing cards. Wallet funding and history remain accessible; no destruction is required.',
                    style: TextStyle(
                      fontFamilyFallback: ['Inter'],
                      fontSize: 12.0,
                      color: Brand.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: context.dsH(16)),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                TextButton(
                  onPressed: () =>
                      Navigator.pop(context, CardCapacityAction.cards),
                  child: const Text('View all existing cards'),
                ),
                Text(
                  '·',
                  style: TextStyle(
                    fontFamilyFallback: const ['Inter'],
                    color: Brand.primary,
                    fontSize: context.dsSp(14),
                  ),
                ),
                TextButton(
                  onPressed: () =>
                      Navigator.pop(context, CardCapacityAction.history),
                  child: const Text('Card history'),
                ),
              ],
            ),
            SizedBox(height: context.dsH(32)),
            BondeButton.primary(
              borderRadius: 28,
              showProcessing: false,
              label: premium
                  ? 'Manage cards'
                  : access.subscriptionExpired
                  ? 'Renew subscription'
                  : 'Upgrade to Premium',
              onPressed: () => Navigator.pop(
                context,
                premium ? CardCapacityAction.cards : CardCapacityAction.premium,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _panel(
    BuildContext context, {
    required Widget child,
    bool warning = false,
  }) => Container(
    padding: EdgeInsets.all(context.dsW(16)),
    decoration: BoxDecoration(
      color: warning
          ? Brand.primary.withValues(alpha: .08)
          : Colors.transparent,
      border: Border.all(
        color: warning
            ? Brand.primary.withValues(alpha: .25)
            : const Color(0xFF2C2C2E),
      ),
      borderRadius: BorderRadius.circular(context.dsR(16)),
    ),
    child: child,
  );
}

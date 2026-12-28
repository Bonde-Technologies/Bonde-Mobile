import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/responsive.dart';
import '../card_assets.dart';
import 'cards_design.dart';
import 'create_card_controls.dart';

enum CardConfirmationAction { pause, destroy }

Future<bool?> showCardActionConfirmation(
  BuildContext context,
  CardConfirmationAction action,
) => showModalBottomSheet<bool>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Brand.surfaceContainer,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(context.dsR(28))),
  ),
  builder: (_) =>
      CardsDesign(child: CardActionConfirmationSheet(action: action)),
);

class CardActionConfirmationSheet extends StatelessWidget {
  const CardActionConfirmationSheet({super.key, required this.action});

  final CardConfirmationAction action;

  @override
  Widget build(BuildContext context) {
    final destructive = action != CardConfirmationAction.pause;
    final color = destructive ? Brand.error : Brand.primary;
    final label = switch (action) {
      CardConfirmationAction.pause => 'Pause',
      CardConfirmationAction.destroy => 'Destroy',
    };
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Align(
              alignment: Alignment.centerLeft,
              child: CreateCardSheetCloseButton(),
            ),
            SizedBox(height: context.dsH(16)),
            Image.asset(
              switch (action) {
                CardConfirmationAction.pause => CardAssets.pauseCard,
                CardConfirmationAction.destroy => CardAssets.destroyCard,
              },
              width: 72.0,
              height: 72.0,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 16.0),
            Text(
              '$label card?',
              style: const TextStyle(
                color: Brand.onSurface,
                fontSize: 24.0,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: context.dsH(8)),
            Text(
              switch (action) {
                CardConfirmationAction.pause =>
                  'You won’t be able to use this card while paused. Resume it anytime to use it again.',
                CardConfirmationAction.destroy =>
                  'Destroying this card permanently disables it. Remaining funds return after provider deactivation and pending purchases resolve. Your transaction history remains available.',
              },
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Brand.onSurfaceVariant,
                fontSize: context.dsSp(13),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20.0),
            Row(
              children: [
                Expanded(
                  child: _button(
                    context,
                    'Cancel',
                    Brand.surfaceContainerHigh,
                    false,
                  ),
                ),
                SizedBox(width: context.dsW(12)),
                Expanded(
                  child: _button(
                    context,
                    label,
                    destructive ? const Color(0xFF421C1F) : color,
                    true,
                  ),
                ),
              ],
            ),
            SizedBox(height: context.dsH(12)),
          ],
        ),
      ),
    );
  }

  Widget _button(
    BuildContext context,
    String label,
    Color color,
    bool result,
  ) => FilledButton(
    onPressed: () => Navigator.pop(context, result),
    style: FilledButton.styleFrom(
      backgroundColor: color,
      foregroundColor: Brand.onSurface,
      minimumSize: const Size(0, 44.0),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: const TextStyle(
        fontFamily: 'Geist',
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
    ),
    child: Text(
      label,
      style: TextStyle(fontSize: context.dsSp(15), fontWeight: FontWeight.w700),
    ),
  );
}

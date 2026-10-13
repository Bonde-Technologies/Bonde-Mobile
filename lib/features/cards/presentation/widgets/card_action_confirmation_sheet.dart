import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/responsive.dart';
import '../card_assets.dart';
import 'card_png_icon.dart';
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
  builder: (_) => CardActionConfirmationSheet(action: action),
);

class CardActionConfirmationSheet extends StatelessWidget {
  const CardActionConfirmationSheet({super.key, required this.action});

  final CardConfirmationAction action;

  @override
  Widget build(BuildContext context) {
    final destroy = action == CardConfirmationAction.destroy;
    final color = destroy ? Brand.error : Brand.primary;
    final label = destroy ? 'Destroy' : 'Pause';
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.all(context.dsW(24)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Align(
              alignment: Alignment.centerLeft,
              child: CreateCardSheetCloseButton(),
            ),
            SizedBox(height: context.dsH(16)),
            CardPngIcon(
              destroy ? CardAssets.destroyCard : CardAssets.pauseCard,
              untinted: true,
              size: 72,
            ),
            SizedBox(height: context.dsH(20)),
            Text(
              '$label card?',
              style: TextStyle(
                color: Brand.onSurface,
                fontSize: context.dsSp(20),
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: context.dsH(8)),
            Text(
              destroy
                  ? 'Destroying this card will permanently disable it. You’ll no longer be able to use it for transactions.'
                  : 'You won’t be able to use this card while paused. Resume it anytime to use it again.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Brand.onSurfaceVariant,
                fontSize: context.dsSp(13),
                height: 1.4,
              ),
            ),
            SizedBox(height: context.dsH(24)),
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
                    destroy ? const Color(0xFFB71C1C) : color,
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
      minimumSize: Size(0, context.dsH(50)),
      shape: const StadiumBorder(),
    ),
    child: Text(
      label,
      style: TextStyle(fontSize: context.dsSp(15), fontWeight: FontWeight.w700),
    ),
  );
}

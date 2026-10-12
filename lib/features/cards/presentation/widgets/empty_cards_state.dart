import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/bonde_button.dart';
import '../card_assets.dart';
import 'card_png_icon.dart';

/// Empty state for the cards list: shown both when the user has no cards at
/// all (with the create CTA) and when a variant/status filter hides every
/// card (no CTA, explains how to reset).
class EmptyCardsState extends StatelessWidget {
  const EmptyCardsState({
    super.key,
    this.title = 'No cards yet',
    this.subtitle =
        'Create a virtual card to start spending online and in-app.',
    this.onCreate,
  });

  final String title;
  final String subtitle;
  final VoidCallback? onCreate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: EdgeInsets.all(context.dsW(28)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: context.dsR(96),
              height: context.dsR(96),
              padding: EdgeInsets.all(context.dsW(22)),
              decoration: const BoxDecoration(
                color: Brand.surfaceContainer,
                shape: BoxShape.circle,
              ),
              child: const CardPngIcon(
                CardAssets.emptyCard,
                color: Brand.onSurfaceVariant,
                size: 52,
              ),
            ),
            SizedBox(height: context.dsH(20)),
            Text(
              title,
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            SizedBox(height: context.dsH(8)),
            Text(
              subtitle,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Brand.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            if (onCreate != null) ...<Widget>[
              SizedBox(height: context.dsH(20)),
              BondeButton.primary(onPressed: onCreate, label: 'Create a card'),
            ],
          ],
        ),
      ),
    );
  }
}

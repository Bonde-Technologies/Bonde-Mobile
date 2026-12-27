import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/date_helpers.dart';
import '../../../../core/utils/responsive.dart';
import '../../data/card_models.dart';
import '../card_assets.dart';
import 'card_history_description.dart';
import 'card_png_icon.dart';

class CardHistoryTimeline extends StatelessWidget {
  const CardHistoryTimeline({super.key, required this.entries});
  final List<CardHistoryDto> entries;

  (String, String) _presentation(String event) => switch (event) {
    'resume' => ('Card Resumed', CardAssets.cardResumed),
    'pause' => ('Card Paused', CardAssets.cardPaused),
    'limit' => ('Limit Changed', CardAssets.limitChanged),
    'create' => ('Card Created', CardAssets.cardCreated),
    'allocate' => ('Funds allocated to card', CardAssets.historyLog),
    'return' => ('Funds returned to wallet', CardAssets.historyLog),
    'cancel' => ('Card Destroyed', CardAssets.destroy),
    'update' => ('Edit Rules', CardAssets.limitChanged),
    'rules.update' => ('Edit Rules', CardAssets.limitChanged),
    'lock.create' => ('Rule Added', CardAssets.limitChanged),
    'lock.update' => ('Rule Changed', CardAssets.limitChanged),
    'lock.delete' => ('Rule Removed', CardAssets.limitChanged),
    'merchant.add' => ('Merchant Added', CardAssets.allowedMerchants),
    'merchant.remove' => ('Merchant Removed', CardAssets.allowedMerchants),
    'category.create' => ('Category Added', CardAssets.allowedCategories),
    'category.delete' => ('Category Removed', CardAssets.allowedCategories),
    _ => (event.replaceAll(RegExp(r'[._]'), ' '), CardAssets.historyLog),
  };

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(context.dsW(16)),
    decoration: BoxDecoration(
      color: Brand.surfaceContainer,
      borderRadius: BorderRadius.circular(context.dsR(16)),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < entries.length; i++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: context.dsW(32),
                  child: Column(
                    children: [
                      SizedBox(
                        width: context.dsW(32),
                        height: context.dsW(32),
                        child: Center(
                          child: CardPngIcon(
                            _presentation(entries[i].event).$2,
                            color: switch (entries[i].event) {
                              'resume' => Brand.success,
                              'pause' => Brand.primary,
                              _ => Colors.white,
                            },
                            size: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: context.dsW(14)),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      top: context.dsH(4),
                      bottom: context.dsH(i == entries.length - 1 ? 0 : 12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                _presentation(entries[i].event).$1,
                                style: TextStyle(
                                  fontFamilyFallback: const ['Inter'],
                                  fontSize: context.dsSp(14),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            SizedBox(width: context.dsW(12)),
                            Flexible(
                              child: Text(
                                DateHelpers.full(
                                  entries[i].createdAt.toLocal(),
                                ),
                                textAlign: TextAlign.right,
                                style: TextStyle(
                                  fontFamilyFallback: const ['Inter'],
                                  color: Brand.onSurfaceVariant,
                                  fontSize: context.dsSp(11),
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: context.dsH(4)),
                        Text(
                          cardHistoryDescription(entries[i], entries),
                          style: TextStyle(
                            fontFamilyFallback: const ['Inter'],
                            color: Brand.onSurfaceVariant,
                            fontSize: context.dsSp(12),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

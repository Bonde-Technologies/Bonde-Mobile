import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/bonde_button.dart';
import '../../../../core/widgets/bonde_filter_pill.dart';
import '../../cards_list_cubit.dart';
import '../../data/card_models.dart';

/// Presents the filter sheet and resolves to a [CardsFilter], or `null` when
/// dismissed without applying.
Future<CardsFilter?> showFilterCardsSheet(
  BuildContext context,
  CardsFilter initial,
) => showModalBottomSheet<CardsFilter>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (_) => _FilterCardsBottomSheet(initial: initial),
);

/// "Filter cards" sheet: a status filter applied server-side and a variant
/// ("auto rules") filter applied client-side against the loaded variants.
class _FilterCardsBottomSheet extends StatefulWidget {
  const _FilterCardsBottomSheet({required this.initial});

  final CardsFilter initial;

  @override
  State<_FilterCardsBottomSheet> createState() =>
      _FilterCardsBottomSheetState();
}

class _FilterCardsBottomSheetState extends State<_FilterCardsBottomSheet> {
  late CardsStatusFilter _status;
  CardVariant? _variant;

  @override
  void initState() {
    super.initState();
    _status = widget.initial.status;
    _variant = widget.initial.variantType;
  }

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Brand.surfaceContainer,
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(context.dsR(28)),
      ),
    ),
    padding: EdgeInsets.fromLTRB(
      context.dsW(20),
      context.dsH(16),
      context.dsW(20),
      context.dsH(16),
    ),
    child: SafeArea(
      top: false,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  'Filter cards',
                  style: TextStyle(
                    color: Brand.onSurface,
                    fontSize: context.dsSp(18),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: context.dsW(32),
                    height: context.dsW(32),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Brand.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(context.dsR(10)),
                    ),
                    child: Icon(
                      Icons.close,
                      color: Brand.onSurface,
                      size: context.dsW(18),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: context.dsH(20)),
            const _SectionLabel('Status'),
            SizedBox(height: context.dsH(10)),
            Wrap(
              spacing: context.dsW(8),
              runSpacing: context.dsH(8),
              children: <Widget>[
                for (final option in CardsStatusFilter.values)
                  BondeFilterPill(
                    label: option.label,
                    isSelected: _status == option,
                    onTap: () => setState(() => _status = option),
                  ),
              ],
            ),
            SizedBox(height: context.dsH(20)),
            const _SectionLabel('Rules'),
            SizedBox(height: context.dsH(10)),
            Wrap(
              spacing: context.dsW(8),
              runSpacing: context.dsH(8),
              children: <Widget>[
                BondeFilterPill(
                  label: 'All rules',
                  isSelected: _variant == null,
                  onTap: () => setState(() => _variant = null),
                ),
                for (final variant in CardVariant.values)
                  BondeFilterPill(
                    label: variant.label,
                    isSelected: _variant == variant,
                    onTap: () => setState(() => _variant = variant),
                  ),
              ],
            ),
            SizedBox(height: context.dsH(24)),
            BondeButton.primary(
              label: 'Apply filter',
              onPressed: () => Navigator.of(
                context,
              ).pop(CardsFilter(status: _status, variantType: _variant)),
            ),
            SizedBox(height: context.dsH(8)),
          ],
        ),
      ),
    ),
  );
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      color: Brand.onSurfaceVariant,
      fontSize: context.dsSp(13),
      fontWeight: FontWeight.w600,
      letterSpacing: 0.3,
    ),
  );
}

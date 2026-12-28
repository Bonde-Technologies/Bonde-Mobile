import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/bonde_button.dart';
import '../../cards_list_cubit.dart';
import '../../data/card_models.dart';
import 'cards_design.dart';

Future<CardsFilter?> showFilterCardsSheet(
  BuildContext context,
  CardsFilter initial,
) => showModalBottomSheet<CardsFilter>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (_) => CardsDesign(child: _FilterCardsBottomSheet(initial: initial)),
);

class _FilterCardsBottomSheet extends StatefulWidget {
  const _FilterCardsBottomSheet({required this.initial});
  final CardsFilter initial;

  @override
  State<_FilterCardsBottomSheet> createState() =>
      _FilterCardsBottomSheetState();
}

class _FilterCardsBottomSheetState extends State<_FilterCardsBottomSheet> {
  late CardsStatusFilter _status = widget.initial.status;
  late CardVariant? _variant = widget.initial.variantType;

  void _reset() => setState(() {
    _status = CardsStatusFilter.all;
    _variant = null;
  });

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: const Color(0xFF1B1A1C),
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(context.dsR(28)),
      ),
    ),
    padding: const EdgeInsets.all(16.0),
    child: SafeArea(
      top: false,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: SizedBox.square(
                dimension: 44.0,
                child: IconButton(
                  tooltip: 'Close filter',
                  style: IconButton.styleFrom(
                    padding: EdgeInsets.zero,
                    backgroundColor: const Color(0xFF161618),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(context.dsR(10)),
                    ),
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close, size: context.dsW(18)),
                ),
              ),
            ),
            SizedBox(height: context.dsH(16)),
            Text(
              'Filter cards',
              style: TextStyle(
                fontFamilyFallback: const ['Inter'],
                color: Colors.white,
                fontSize: context.dsSp(20),
                fontWeight: FontWeight.w500,
              ),
            ),
            SizedBox(height: context.dsH(20)),
            const _SectionLabel('Card Type'),
            SizedBox(height: context.dsH(12)),
            _OptionGrid(
              children: [
                _RadioOption(
                  label: 'All type',
                  selected: _variant == null,
                  onSelect: () => setState(() => _variant = null),
                ),
                for (final variant in CardVariant.values)
                  _RadioOption(
                    label: variant.label,
                    selected: _variant == variant,
                    onSelect: () => setState(() => _variant = variant),
                  ),
              ],
            ),
            const SizedBox(height: 18.0),
            const _SectionLabel('Card Status'),
            SizedBox(height: context.dsH(12)),
            _OptionGrid(
              children: [
                for (final status in const [
                  CardsStatusFilter.all,
                  CardsStatusFilter.active,
                  CardsStatusFilter.expired,
                  CardsStatusFilter.cancelled,
                ])
                  _RadioOption(
                    label: status.label,
                    selected: _status == status,
                    onSelect: () => setState(() => _status = status),
                  ),
              ],
            ),
            SizedBox(height: context.dsH(28)),
            BondeButton.primary(
              borderRadius: 28,
              showProcessing: false,
              label: 'Apply Filter',
              onPressed: () => Navigator.of(
                context,
              ).pop(CardsFilter(status: _status, variantType: _variant)),
            ),
            SizedBox(height: context.dsH(16)),
            Center(
              child: TextButton(
                onPressed: _reset,
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(
                    horizontal: context.dsW(16),
                    vertical: context.dsH(8),
                  ),
                ),
                child: const Text(
                  'Reset',
                  style: TextStyle(
                    fontFamilyFallback: ['Inter'],
                    fontSize: 14.0,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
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
      fontFamilyFallback: const ['Inter'],
      color: const Color(0xFF8E8E93),
      fontSize: context.dsSp(14),
      fontWeight: FontWeight.w500,
    ),
  );
}

/// Two columns like the reference, with row heights that can grow with text.
class _OptionGrid extends StatelessWidget {
  const _OptionGrid({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final gap = context.dsW(8);
      return Wrap(
        spacing: gap,
        runSpacing: context.dsH(8),
        children: [
          for (final child in children)
            SizedBox(
              width:
                  MediaQuery.textScalerOf(context).scale(14) > 20 ||
                      constraints.maxWidth < 310
                  ? constraints.maxWidth
                  : (constraints.maxWidth - gap) / 2,
              child: child,
            ),
        ],
      );
    },
  );
}

class _RadioOption extends StatelessWidget {
  const _RadioOption({
    required this.label,
    required this.selected,
    required this.onSelect,
  });
  final String label;
  final bool selected;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) => Semantics(
    checked: selected,
    inMutuallyExclusiveGroup: true,
    child: InkWell(
      onTap: onSelect,
      borderRadius: BorderRadius.circular(context.dsR(8)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44.0),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: context.dsH(6)),
          child: Row(
            children: [
              Container(
                width: 16.0,
                height: 16.0,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? Brand.primary : const Color(0xFF8E8E93),
                    width: 2,
                  ),
                ),
                child: selected
                    ? Center(
                        child: Container(
                          width: context.dsW(8),
                          height: context.dsW(8),
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Brand.primary,
                          ),
                        ),
                      )
                    : null,
              ),
              SizedBox(width: context.dsW(10)),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontFamilyFallback: const ['Inter'],
                    color: Colors.white,
                    fontSize: context.dsSp(14),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

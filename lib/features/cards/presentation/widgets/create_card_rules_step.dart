import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/date_helpers.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/bonde_calendar_picker_dialog.dart';
import '../../../../core/widgets/bonde_scrollable_body.dart';
import '../../../../core/widgets/bonde_text_field.dart';
import '../../../../core/widgets/bonde_time_picker_dialog.dart';
import '../../create_card_cubit.dart';
import '../../data/card_models.dart';
import '../card_assets.dart';
import 'card_png_icon.dart';
import 'create_card_inline_error.dart';
import 'limit_amount_field.dart';

/// Step 2: the per-type rules panel. Dispatches to the six distinct layouts —
/// one for every [CardVariant] — so each card type exposes exactly the fields
/// its backend rule needs.
class CreateCardRulesStep extends StatelessWidget {
  const CreateCardRulesStep({
    super.key,
    required this.state,
    required this.cubit,
  });

  final CreateCardState state;
  final CreateCardCubit cubit;

  @override
  Widget build(BuildContext context) => BondeScrollableBody(
    padding: EdgeInsets.fromLTRB(
      context.dsW(20),
      context.dsH(16),
      context.dsW(20),
      context.dsH(24),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          'Set the rules',
          style: TextStyle(
            color: Brand.onSurface,
            fontSize: context.dsSp(20),
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: context.dsH(4)),
        Text(
          '${state.variant.label}: ${cardVariantDescriptions[state.variant]}',
          style: TextStyle(
            color: Brand.onSurfaceVariant,
            fontSize: context.dsSp(14),
          ),
        ),
        SizedBox(height: context.dsH(20)),
        switch (state.variant) {
          CardVariant.selfDestruct => _SelfDestructRule(
            state: state,
            cubit: cubit,
          ),
          CardVariant.timeLocked => _TimeRule(state: state, cubit: cubit),
          CardVariant.budgetLocked => _BudgetRule(
            state: state,
            cubit: cubit,
          ),
          CardVariant.merchantLocked => _MerchantRule(
            state: state,
            cubit: cubit,
          ),
          CardVariant.categoryLocked => _CategoryRule(
            state: state,
            cubit: cubit,
          ),
          CardVariant.standard => const _StandardRule(),
        },
        if (state.error case final String error?) ...<Widget>[
          SizedBox(height: context.dsH(6)),
          CreateCardInlineError(error),
        ],
      ],
    ),
  );
}

/// Panel chrome: the variant glyph, its name and a short "what happens" line.
class _RuleHeader extends StatelessWidget {
  const _RuleHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final String icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      CardPngIcon(icon, color: Brand.primary, size: 30),
      SizedBox(width: context.dsW(12)),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              title,
              style: TextStyle(
                color: Brand.onSurface,
                fontSize: context.dsSp(16),
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: context.dsH(2)),
            Text(
              subtitle,
              style: TextStyle(
                color: Brand.onSurfaceVariant,
                fontSize: context.dsSp(13),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

// ---------------------------------------------------------------------------
// Self-destruct
// ---------------------------------------------------------------------------

class _SelfDestructRule extends StatelessWidget {
  const _SelfDestructRule({required this.state, required this.cubit});

  final CreateCardState state;
  final CreateCardCubit cubit;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(context.dsW(16)),
    decoration: BoxDecoration(
      color: Brand.surfaceContainer,
      borderRadius: BorderRadius.circular(context.dsR(16)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const _RuleHeader(
          icon: CardAssets.selfDestruct,
          title: 'Uses before self-destruct',
          subtitle: 'The card destroys itself after this many successful '
              'transactions.',
        ),
        SizedBox(height: context.dsH(16)),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text(
              'Uses',
              style: TextStyle(
                color: Brand.onSurface,
                fontSize: context.dsSp(14),
                fontWeight: FontWeight.w600,
              ),
            ),
            _Counter(
              value: state.usageLimit,
              onChanged: cubit.setUsageLimit,
            ),
          ],
        ),
        SizedBox(height: context.dsH(4)),
        Text(
          state.usageLimit == 1
              ? 'One use, then the card is destroyed.'
              : '${state.usageLimit} uses, then the card is destroyed.',
          style: TextStyle(
            color: Brand.onSurfaceVariant,
            fontSize: context.dsSp(13),
          ),
        ),
      ],
    ),
  );
}

class _Counter extends StatelessWidget {
  const _Counter({required this.value, required this.onChanged});

  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget button(IconData icon, {required bool enabled, required VoidCallback onTap}) =>
        Material(
          color: Brand.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(context.dsR(10)),
          child: InkWell(
            onTap: enabled ? onTap : null,
            borderRadius: BorderRadius.circular(context.dsR(10)),
            child: SizedBox(
              width: context.dsW(40),
              height: context.dsW(40),
              child: Icon(
                icon,
                size: context.dsW(20),
                color: enabled ? Brand.onSurface : Brand.outline,
              ),
            ),
          ),
        );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        button(
          Icons.remove_rounded,
          enabled: value > 1,
          onTap: () => onChanged(value - 1),
        ),
        SizedBox(
          width: context.dsW(52),
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Brand.onSurface,
              fontSize: context.dsSp(18),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        button(Icons.add_rounded, enabled: true, onTap: () => onChanged(value + 1)),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Time lock
// ---------------------------------------------------------------------------

class _TimeRule extends StatelessWidget {
  const _TimeRule({required this.state, required this.cubit});

  final CreateCardState state;
  final CreateCardCubit cubit;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(context.dsW(16)),
    decoration: BoxDecoration(
      color: Brand.surfaceContainer,
      borderRadius: BorderRadius.circular(context.dsR(16)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const _RuleHeader(
          icon: CardAssets.activePeriod,
          title: 'Active period',
          subtitle: 'Pick when the card works. Outside this window it is '
              'declined.',
        ),
        SizedBox(height: context.dsH(16)),
        _DateTimeTile(
          label: 'Starts',
          value: state.start,
          fallback: DateTime.now(),
          onPick: (DateTime picked) => cubit.setStart(picked),
        ),
        SizedBox(height: context.dsH(10)),
        _DateTimeTile(
          label: 'Expires',
          value: state.end,
          fallback:
              state.start == null
                  ? DateTime.now().add(const Duration(days: 1))
                  : state.start!.add(const Duration(days: 1)),
          onPick: (DateTime picked) => cubit.setEnd(picked),
        ),
      ],
    ),
  );
}

class _DateTimeTile extends StatelessWidget {
  const _DateTimeTile({
    required this.label,
    required this.value,
    required this.fallback,
    required this.onPick,
  });

  final String label;
  final DateTime? value;
  final DateTime fallback;
  final ValueChanged<DateTime> onPick;

  Future<void> _pick(BuildContext context) async {
    final DateTime? date = await showDialog<DateTime>(
      context: context,
      builder: (_) => BondeCalendarPickerDialog(initialDate: value ?? fallback),
    );
    if (date == null || !context.mounted) return;
    final BondeTimePickerResult? time = await showDialog<BondeTimePickerResult>(
      context: context,
      builder: (_) => const BondeTimePickerDialog(),
    );
    if (time == null) return;
    final TimeOfDay timeOfDay = time.toTimeOfDay();
    onPick(
      DateTime(date.year, date.month, date.day, timeOfDay.hour, timeOfDay.minute),
    );
  }

  @override
  Widget build(BuildContext context) => Material(
    color: Brand.surfaceContainerHigh,
    borderRadius: BorderRadius.circular(context.dsR(14)),
    child: InkWell(
      onTap: () => _pick(context),
      borderRadius: BorderRadius.circular(context.dsR(14)),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: context.dsW(14),
          vertical: context.dsH(12),
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(context.dsR(14)),
          border: Border.all(color: Brand.outline),
        ),
        child: Row(
          children: <Widget>[
            const CardPngIcon(CardAssets.activePeriod, color: Brand.primary, size: 22),
            SizedBox(width: context.dsW(12)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    label,
                    style: TextStyle(
                      color: Brand.onSurfaceVariant,
                      fontSize: context.dsSp(13),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(height: context.dsH(2)),
                  Text(
                    value == null ? 'Tap to set' : DateHelpers.full(value!),
                    style: TextStyle(
                      color: value == null ? Brand.onSurfaceVariant : Brand.onSurface,
                      fontSize: context.dsSp(14),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: Brand.outline, size: context.dsW(22)),
          ],
        ),
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
// Budget
// ---------------------------------------------------------------------------

class _BudgetRule extends StatefulWidget {
  const _BudgetRule({required this.state, required this.cubit});

  final CreateCardState state;
  final CreateCardCubit cubit;

  @override
  State<_BudgetRule> createState() => _BudgetRuleState();
}

class _BudgetRuleState extends State<_BudgetRule> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.state.monthlyLimit,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(context.dsW(16)),
    decoration: BoxDecoration(
      color: Brand.surfaceContainer,
      borderRadius: BorderRadius.circular(context.dsR(16)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const _RuleHeader(
          icon: CardAssets.maxLimit,
          title: 'Monthly budget',
          subtitle: 'The card stops approving once it hits this much in a '
              'month.',
        ),
        SizedBox(height: context.dsH(16)),
        LimitAmountField(
          controller: _controller,
          label: 'Monthly limit',
          hint: 'e.g. 7000',
          prefixIconAsset: CardAssets.maxLimit,
          onChanged: widget.cubit.setMonthlyLimit,
        ),
      ],
    ),
  );
}

// ---------------------------------------------------------------------------
// Merchant allowlist
// ---------------------------------------------------------------------------

class _MerchantRule extends StatefulWidget {
  const _MerchantRule({required this.state, required this.cubit});

  final CreateCardState state;
  final CreateCardCubit cubit;

  @override
  State<_MerchantRule> createState() => _MerchantRuleState();
}

class _MerchantRuleState extends State<_MerchantRule> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _add() {
    if (_controller.text.trim().isEmpty) return;
    widget.cubit.addMerchant(_controller.text);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(context.dsW(16)),
    decoration: BoxDecoration(
      color: Brand.surfaceContainer,
      borderRadius: BorderRadius.circular(context.dsR(16)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const _RuleHeader(
          icon: CardAssets.allowedMerchants,
          title: 'Allowed merchants',
          subtitle: 'The card is declined everywhere else. Add merchant names '
              'freehand.',
        ),
        SizedBox(height: context.dsH(16)),
        BondeTextField(
          controller: _controller,
          hint: 'e.g. Jumia',
          textInputAction: TextInputAction.done,
          prefixIconAsset: CardAssets.allowedMerchants,
          onSubmitted: (_) => _add(),
          suffixIcon: IconButton(
            onPressed: _add,
            tooltip: 'Add merchant',
            icon: Icon(Icons.add_rounded, color: Brand.primary, size: context.dsW(24)),
          ),
        ),
        if (widget.state.merchants.isNotEmpty) ...<Widget>[
          SizedBox(height: context.dsH(12)),
          Wrap(
            spacing: context.dsW(8),
            runSpacing: context.dsH(8),
            children: <Widget>[
              for (final String name in widget.state.merchants)
                InputChip(
                  label: Text(name),
                  onDeleted: () => widget.cubit.removeMerchant(name),
                  deleteIcon: Icon(Icons.close_rounded, size: context.dsW(16)),
                  backgroundColor: Brand.surfaceContainerHigh,
                  labelStyle: TextStyle(
                    color: Brand.onSurface,
                    fontSize: context.dsSp(13),
                  ),
                  side: const BorderSide(color: Brand.outline),
                ),
            ],
          ),
        ],
      ],
    ),
  );
}

// ---------------------------------------------------------------------------
// Category allowlist
// ---------------------------------------------------------------------------

class _CategoryRule extends StatelessWidget {
  const _CategoryRule({required this.state, required this.cubit});

  final CreateCardState state;
  final CreateCardCubit cubit;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(context.dsW(16)),
    decoration: BoxDecoration(
      color: Brand.surfaceContainer,
      borderRadius: BorderRadius.circular(context.dsR(16)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const _RuleHeader(
          icon: CardAssets.allowedCategories,
          title: 'Allowed categories',
          subtitle: 'The card is declined in every other category. Pick at '
              'least one.',
        ),
        SizedBox(height: context.dsH(16)),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisSpacing: context.dsH(10),
          crossAxisSpacing: context.dsW(10),
          childAspectRatio: 2.2,
          children: <Widget>[
            for (final CardRestrictedCategory category
                in CardRestrictedCategory.values)
              _CategoryTile(
                category: category,
                selected: state.categories.contains(category),
                onTap: () => cubit.toggleCategory(category),
              ),
          ],
        ),
      ],
    ),
  );
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final CardRestrictedCategory category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected
        ? Brand.primary.withValues(alpha: 0.12)
        : Brand.surfaceContainerHigh,
    borderRadius: BorderRadius.circular(context.dsR(12)),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(context.dsR(12)),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: context.dsW(8)),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(context.dsR(12)),
          border: Border.all(
            color: selected ? Brand.primary : Brand.outline,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            CardPngIcon(
              CardAssets.categoryIcon(category),
              color: selected ? Brand.primary : Brand.onSurfaceVariant,
              size: 24,
            ),
            SizedBox(height: context.dsH(4)),
            Text(
              category.displayLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: selected ? Brand.primary : Brand.onSurface,
                fontSize: context.dsSp(12),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
// Standard
// ---------------------------------------------------------------------------

class _StandardRule extends StatelessWidget {
  const _StandardRule();

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(context.dsW(16)),
    decoration: BoxDecoration(
      color: Brand.surfaceContainer,
      borderRadius: BorderRadius.circular(context.dsR(16)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const CardPngIcon(
          CardAssets.standard,
          color: Brand.onSurfaceVariant,
          size: 26,
        ),
        SizedBox(width: context.dsW(12)),
        Expanded(
          child: Text(
            'A standard card has no spending rules. Continue to review and '
            'create it.',
            style: TextStyle(
              color: Brand.onSurfaceVariant,
              fontSize: context.dsSp(14),
              height: 1.4,
            ),
          ),
        ),
      ],
    ),
  );
}
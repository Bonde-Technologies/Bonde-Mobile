import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/date_helpers.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/bonde_calendar_picker_dialog.dart';
import '../../../../core/widgets/bonde_scrollable_body.dart';
import '../../../../core/widgets/bonde_time_picker_dialog.dart';
import '../../create_card_cubit.dart';
import '../../data/card_models.dart';
import '../card_assets.dart';
import '../cards_action_owner.dart';
import 'card_png_icon.dart';
import 'choose_category_sheet.dart';
import 'choose_merchant_sheet.dart';
import 'create_card_controls.dart';
import 'limit_amount_field.dart';
import 'merchant_catalog.dart';

/// Step 2: the shared name / spend cards plus the six distinct rule layouts —
/// one for every [CardVariant] — so each card type exposes exactly the fields
/// its backend rule needs.
class CreateCardRulesStep extends StatefulWidget {
  const CreateCardRulesStep({
    super.key,
    required this.state,
    required this.cubit,
    this.editing = false,
  });

  final bool editing;
  final CreateCardState state;
  final CreateCardCubit cubit;

  @override
  State<CreateCardRulesStep> createState() => _CreateCardRulesStepState();
}

class _CreateCardRulesStepState extends State<CreateCardRulesStep> {
  late final TextEditingController _nickname = TextEditingController(
    text: widget.state.nickname,
  );
  late final TextEditingController _maxSpend = TextEditingController(
    text: widget.state.maxSpendLimit,
  );

  @override
  void dispose() {
    _nickname.dispose();
    _maxSpend.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final CreateCardState state = widget.state;
    return BondeScrollableBody(
      padding: EdgeInsets.fromLTRB(16.0, context.dsH(8), 16.0, 18.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _NameCard(controller: _nickname, onChanged: widget.cubit.setNickname),
          if (!widget.editing && state.requiresMaxSpendLimit) ...<Widget>[
            SizedBox(height: context.dsH(16)),
            _MaxSpendCard(
              controller: _maxSpend,
              onChanged: widget.cubit.setMaxSpendLimit,
            ),
          ],
          switch (state.variant) {
            CardVariant.selfDestruct => _SelfDestructRule(
              state: state,
              cubit: widget.cubit,
            ),
            CardVariant.timeLocked => _TimeRule(
              state: state,
              cubit: widget.cubit,
            ),
            CardVariant.budgetLocked => _BudgetRule(
              state: state,
              cubit: widget.cubit,
            ),
            CardVariant.merchantLocked => _MerchantRule(
              state: state,
              cubit: widget.cubit,
            ),
            CardVariant.categoryLocked => _CategoryRule(
              state: state,
              cubit: widget.cubit,
            ),
            CardVariant.standard => const SizedBox.shrink(),
          },
          if (widget.editing && state.requiresMaxSpendLimit) ...[
            const SizedBox(height: 16),
            _MaxSpendCard(
              controller: _maxSpend,
              onChanged: widget.cubit.setMaxSpendLimit,
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Shared cards
// ---------------------------------------------------------------------------

const int _nicknameMaxLength = 25;

class _NameCard extends StatelessWidget {
  const _NameCard({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => _RuleCard(
    subtitle: 'Card Name (Optional)',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: 'e.g. Everyday spending',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Brand.outline),
            ),
          ),
          textInputAction: TextInputAction.next,
          inputFormatters: <TextInputFormatter>[
            LengthLimitingTextInputFormatter(_nicknameMaxLength),
          ],
          onChanged: onChanged,
        ),
        SizedBox(height: context.dsH(6)),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (_, TextEditingValue value, _) => CreateCardCounter(
            current: value.text.length,
            max: _nicknameMaxLength,
          ),
        ),
      ],
    ),
  );
}

class _MaxSpendCard extends StatelessWidget {
  const _MaxSpendCard({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => _RuleCard(
    subtitle: 'Per-purchase limit (including fees)',
    child: LimitAmountField(
      controller: controller,
      emphasized: true,
      hint: 'e.g. 15000',
      onChanged: onChanged,
    ),
  );
}

// ---------------------------------------------------------------------------
// Self-destruct
// ---------------------------------------------------------------------------

class _SelfDestructRule extends StatefulWidget {
  const _SelfDestructRule({required this.state, required this.cubit});

  final CreateCardState state;
  final CreateCardCubit cubit;

  @override
  State<_SelfDestructRule> createState() => _SelfDestructRuleState();
}

class _SelfDestructRuleState extends State<_SelfDestructRule> {
  late final TextEditingController _uses = TextEditingController(
    text: '${widget.state.usageLimit}',
  );

  @override
  void didUpdateWidget(_SelfDestructRule oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.state.usageLimit != oldWidget.state.usageLimit) {
      final String next = '${widget.state.usageLimit}';
      if (_uses.text != next) _uses.text = next;
    }
  }

  @override
  void dispose() {
    _uses.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool multi = widget.state.usageLimitType == UsageLimitType.multiUse;
    return Padding(
      padding: EdgeInsets.only(top: context.dsH(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const Text(
            'Usage Limit',
            style: TextStyle(
              fontFamilyFallback: ['Inter'],
              color: Brand.onSurface,
              fontSize: 14.0,
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: context.dsH(4)),
          Text(
            'Choose how many times this card can be used before it '
            'automatically deactivates.',
            style: TextStyle(
              fontFamilyFallback: const ['Inter'],
              color: Brand.onSurfaceVariant,
              fontSize: context.dsSp(12),
              height: 1.3,
            ),
          ),
          SizedBox(height: context.dsH(14)),
          _RuleCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                RadioGroup<UsageLimitType>(
                  groupValue: widget.state.usageLimitType,
                  onChanged: (UsageLimitType? value) {
                    if (value != null) widget.cubit.setUsageLimitType(value);
                  },
                  child: Column(
                    children: <Widget>[
                      const _UsageOption(
                        value: UsageLimitType.singleUse,
                        title: 'Single use',
                        subtitle:
                            'The card deactivates after one successful '
                            'transaction.',
                      ),
                      SizedBox(height: context.dsH(12)),
                      const _UsageOption(
                        value: UsageLimitType.multiUse,
                        title: 'Multi use',
                        subtitle:
                            'Choose how many transactions the card can make '
                            'before it self-destructs.',
                      ),
                    ],
                  ),
                ),
                SizedBox(height: context.dsH(16)),
                const Text(
                  'Number of uses',
                  style: TextStyle(
                    fontFamilyFallback: ['Inter'],
                    color: Brand.onSurfaceVariant,
                    fontSize: 12.0,
                  ),
                ),
                SizedBox(height: context.dsH(8)),
                TextField(
                  controller: _uses,
                  enabled: multi,
                  keyboardType: TextInputType.number,
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  style: const TextStyle(
                    fontFamilyFallback: ['Inter'],
                    color: Brand.onSurface,
                    fontSize: 14.0,
                  ),
                  onChanged: (String value) {
                    final int? parsed = int.tryParse(value);
                    if (parsed != null) widget.cubit.setUsageLimit(parsed);
                  },
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: Brand.surfaceContainerHigh,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: context.dsW(16),
                      vertical: context.dsH(14),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(context.dsR(12)),
                      borderSide: const BorderSide(color: Brand.outline),
                    ),
                    disabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(context.dsR(12)),
                      borderSide: const BorderSide(color: Brand.outline),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(context.dsR(12)),
                      borderSide: const BorderSide(
                        color: Brand.primary,
                        width: 1.5,
                      ),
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
}

class _UsageOption extends StatelessWidget {
  const _UsageOption({
    required this.value,
    required this.title,
    required this.subtitle,
  });

  final UsageLimitType value;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      Radio<UsageLimitType>(value: value, activeColor: Brand.primary),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              title,
              style: TextStyle(
                fontFamilyFallback: const ['Inter'],
                color: Brand.onSurface,
                fontSize: context.dsSp(14),
                fontWeight: FontWeight.w500,
              ),
            ),
            SizedBox(height: context.dsH(2)),
            Text(
              subtitle,
              style: TextStyle(
                fontFamilyFallback: const ['Inter'],
                color: Brand.onSurfaceVariant,
                fontSize: context.dsSp(12),
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

// ---------------------------------------------------------------------------
// Time lock
// ---------------------------------------------------------------------------

class _TimeRule extends StatelessWidget {
  const _TimeRule({required this.state, required this.cubit});

  final CreateCardState state;
  final CreateCardCubit cubit;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: context.dsH(16)),
    child: _RuleCard(
      title: 'Active Period',
      subtitle: 'Set the start and end date for this card.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const Text(
            'Start date & time',
            style: TextStyle(
              fontFamilyFallback: ['Inter'],
              color: Brand.onSurfaceVariant,
              fontSize: 12.0,
            ),
          ),
          SizedBox(height: context.dsH(8)),
          _DateTimeTile(
            value: state.start,
            fallback: DateTime.now(),
            onPick: cubit.setStart,
          ),
          SizedBox(height: context.dsH(16)),
          const Text(
            'End date & time',
            style: TextStyle(
              fontFamilyFallback: ['Inter'],
              color: Brand.onSurfaceVariant,
              fontSize: 12.0,
            ),
          ),
          SizedBox(height: context.dsH(8)),
          _DateTimeTile(
            value: state.end,
            fallback: state.start == null
                ? DateTime.now().add(const Duration(days: 1))
                : state.start!.add(const Duration(days: 1)),
            onPick: cubit.setEnd,
          ),
        ],
      ),
    ),
  );
}

class _DateTimeTile extends StatelessWidget {
  const _DateTimeTile({
    required this.value,
    required this.fallback,
    required this.onPick,
  });

  final DateTime? value;
  final DateTime fallback;
  final ValueChanged<DateTime> onPick;

  Future<void> _pick(BuildContext context) async {
    final owner = CardsActionOwner(context);
    try {
      final initialTime = value ?? fallback;
      final DateTime? date = await owner.navigate(
        () => showDialog<DateTime>(
          context: context,
          builder: (_) => BondeCalendarPickerDialog(initialDate: initialTime),
        ),
      );
      if (date == null || !owner.active) return;
      final BondeTimePickerResult? time = await owner.navigate(
        () => showDialog<BondeTimePickerResult>(
          context: context,
          builder: (_) => BondeTimePickerDialog(
            initialHour: initialTime.hour % 12 == 0
                ? 12
                : initialTime.hour % 12,
            initialMinute: initialTime.minute,
            initialSecond: initialTime.second,
            initialIsAm: initialTime.hour < 12,
          ),
        ),
      );
      if (!owner.active || time == null) return;
      final TimeOfDay timeOfDay = time.toTimeOfDay();
      onPick(
        DateTime(
          date.year,
          date.month,
          date.day,
          timeOfDay.hour,
          timeOfDay.minute,
          time.second,
        ),
      );
    } finally {
      owner.dispose();
    }
  }

  @override
  Widget build(BuildContext context) => Material(
    color: Brand.surfaceContainerHigh,
    borderRadius: BorderRadius.circular(context.dsR(12)),
    child: InkWell(
      onTap: () => _pick(context),
      borderRadius: BorderRadius.circular(context.dsR(12)),
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(context.dsR(12)),
          border: Border.all(color: Brand.outline),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: context.dsW(32),
              height: context.dsW(32),
              decoration: BoxDecoration(
                color: Brand.surfaceContainer,
                borderRadius: BorderRadius.circular(context.dsR(8)),
              ),
              child: Center(
                child: CardPngIcon(
                  CardAssets.activePeriod,
                  color: Brand.onSurface,
                  size: context.dsW(18),
                ),
              ),
            ),
            SizedBox(width: context.dsW(12)),
            Expanded(
              child: Text(
                value == null ? 'Tap to set' : DateHelpers.full(value!),
                style: TextStyle(
                  fontFamilyFallback: const ['Inter'],
                  color: value == null
                      ? Brand.onSurfaceVariant
                      : Brand.onSurface,
                  fontSize: 14.0,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right,
              color: Brand.onSurfaceVariant,
              size: 16.0,
            ),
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
  late final TextEditingController _limit = TextEditingController(
    text: widget.state.monthlyLimit,
  );

  @override
  void dispose() {
    _limit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      Padding(
        padding: EdgeInsets.only(top: context.dsH(16)),
        child: _RuleCard(
          title: 'Monthly Budget Limit',
          subtitle:
              'Set the maximum this card can spend each calendar month, including fees.',
          child: LimitAmountField(
            controller: _limit,
            label: 'Budget Amount',
            emphasized: true,
            hint: 'e.g. 7000',
            onChanged: widget.cubit.setMonthlyLimit,
          ),
        ),
      ),
      SizedBox(height: context.dsH(16)),
      _RuleCard(
        child: Row(
          children: <Widget>[
            Container(
              width: 32.0,
              height: 32.0,
              decoration: BoxDecoration(
                color: Brand.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(context.dsR(12)),
              ),
              child: const Center(
                child: CardPngIcon(
                  CardAssets.topUp,
                  color: Brand.onSurface,
                  size: 16.0,
                ),
              ),
            ),
            SizedBox(width: context.dsW(12)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'Allow top-up',
                    style: TextStyle(
                      fontFamilyFallback: ['Inter'],
                      color: Brand.onSurface,
                      fontSize: 14.0,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(height: context.dsH(2)),
                  Text(
                    'Let you add more funds when the balance gets low.',
                    style: TextStyle(
                      fontFamilyFallback: const ['Inter'],
                      color: Brand.onSurfaceVariant,
                      fontSize: context.dsSp(12),
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            Switch(
              value: widget.state.allowTopUp,
              activeThumbColor: Colors.white,
              activeTrackColor: Brand.primary,
              onChanged: widget.cubit.setAllowTopUp,
            ),
          ],
        ),
      ),
      SizedBox(height: context.dsH(16)),
      const Text(
        'Budget notification',
        style: TextStyle(
          fontFamilyFallback: ['Inter'],
          color: Brand.onSurface,
          fontSize: 14.0,
          fontWeight: FontWeight.w500,
        ),
      ),
      SizedBox(height: context.dsH(2)),
      Text(
        'Get notified when you reach certain limits.',
        style: TextStyle(
          fontFamilyFallback: const ['Inter'],
          color: Brand.onSurfaceVariant,
          fontSize: context.dsSp(12),
        ),
      ),
      SizedBox(height: context.dsH(12)),
      _RuleCard(
        padding: EdgeInsets.symmetric(
          horizontal: context.dsW(16),
          vertical: context.dsH(8),
        ),
        child: Column(
          children: <Widget>[
            CreateCardSwitchRow(
              title: '50% spent',
              subtitle: 'Notify me when 50% of the budget is used',
              value: widget.state.notifyHalfSpent,
              onChanged: widget.cubit.setNotifyHalfSpent,
            ),
            const Divider(height: 1, color: Brand.outline),
            CreateCardSwitchRow(
              title: 'Low balance',
              subtitle: 'Notify me when 20% of the monthly budget remains',
              value: widget.state.notifyLowBalance,
              onChanged: widget.cubit.setNotifyLowBalance,
            ),
            const Divider(height: 1, color: Brand.outline),
            CreateCardSwitchRow(
              title: 'Budget reached',
              subtitle: 'Notify me when the budget is fully used',
              value: widget.state.notifyBudgetReached,
              onChanged: widget.cubit.setNotifyBudgetReached,
            ),
          ],
        ),
      ),
    ],
  );
}

// ---------------------------------------------------------------------------
// Merchant allowlist
// ---------------------------------------------------------------------------

class _MerchantRule extends StatelessWidget {
  const _MerchantRule({required this.state, required this.cubit});

  final CreateCardState state;
  final CreateCardCubit cubit;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: context.dsH(16)),
    child: _RuleCard(
      title: 'Allowed Merchant',
      subtitle:
          'Select the merchants that can use this card. Transactions at '
          'other merchants will be declined.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          CreateCardSearchRow(
            hint: 'Search merchants',
            onTap: () => showChooseMerchantSheet(
              context: context,
              selected: state.merchants,
              onLabel: cubit.labelMerchant,
              onToggle: (String name) {
                if (cubit.state.merchants.contains(name)) {
                  cubit.removeMerchant(name);
                } else {
                  cubit.addMerchant(name);
                }
              },
            ),
          ),
          TextFormField(
            initialValue: state.pendingMerchantLabel,
            maxLength: 100,
            decoration: const InputDecoration(
              labelText: 'Merchant not listed? Enter its name',
            ),
            onChanged: cubit.setPendingMerchant,
          ),
          const Text(
            'After creating the card, open merchant setup. A checkout attempt will be declined so you can review and confirm the actual merchant. Entering a name does not authorize that merchant.',
          ),
          SizedBox(height: context.dsH(16)),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Expanded(
                child: Text(
                  'Selected merchants (${state.merchants.length})',
                  style: TextStyle(
                    fontFamilyFallback: const ['Inter'],
                    color: Brand.onSurfaceVariant,
                    fontSize: context.dsSp(12),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (state.merchants.isNotEmpty)
                GestureDetector(
                  onTap: cubit.clearMerchants,
                  child: Text(
                    'Clear all',
                    style: TextStyle(
                      fontFamilyFallback: const ['Inter'],
                      color: Brand.primary,
                      fontSize: context.dsSp(12),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: context.dsH(10)),
          for (final String name in state.merchants)
            Padding(
              padding: EdgeInsets.only(bottom: context.dsH(8)),
              child: _SelectedMerchantRow(
                name: state.merchantLabels[name] ?? 'Selected merchant',
                onRemove: () => cubit.removeMerchant(name),
              ),
            ),
        ],
      ),
    ),
  );
}

class _SelectedMerchantRow extends StatelessWidget {
  const _SelectedMerchantRow({required this.name, required this.onRemove});

  final String name;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(context.dsW(10)),
    decoration: BoxDecoration(
      color: Brand.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(context.dsR(12)),
    ),
    child: Row(
      children: <Widget>[
        Container(
          width: context.dsW(36),
          height: context.dsW(36),
          decoration: BoxDecoration(
            color: Brand.surfaceContainer,
            borderRadius: BorderRadius.circular(context.dsR(8)),
          ),
          child: Center(
            child: CardPngIcon(
              CardAssets.allowedMerchants,
              color: Brand.onSurface,
              size: context.dsW(18),
            ),
          ),
        ),
        SizedBox(width: context.dsW(12)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                name,
                style: TextStyle(
                  fontFamilyFallback: const ['Inter'],
                  color: Brand.onSurface,
                  fontSize: context.dsSp(14),
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                merchantCategoryFor(name),
                style: TextStyle(
                  fontFamilyFallback: const ['Inter'],
                  color: Brand.onSurfaceVariant,
                  fontSize: context.dsSp(11),
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: onRemove,
          tooltip: 'Remove $name',
          icon: Icon(
            Icons.close,
            color: Brand.onSurfaceVariant,
            size: context.dsW(18),
          ),
        ),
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

  void _openSheet(BuildContext context) => showChooseCategorySheet(
    context: context,
    selected: state.categories,
    onToggle: cubit.toggleCategory,
  );

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: context.dsH(16)),
    child: _RuleCard(
      title: 'Allowed Categories',
      subtitle: 'Choose which spending categories this card can be used for.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          CreateCardSearchRow(
            hint: 'Search Categories',
            onTap: () => _openSheet(context),
          ),
          SizedBox(height: context.dsH(12)),
          Align(
            alignment: Alignment.centerRight,
            child: GestureDetector(
              onTap: () => _openSheet(context),
              child: Text(
                'See more',
                style: TextStyle(
                  fontFamilyFallback: const ['Inter'],
                  color: Brand.primary,
                  fontSize: context.dsSp(12),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          SizedBox(height: context.dsH(12)),
          LayoutBuilder(
            builder: (context, box) {
              final single =
                  box.maxWidth < 310 ||
                  MediaQuery.textScalerOf(context).scale(14) > 20;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final category in CardRestrictedCategory.values)
                    SizedBox(
                      width: single ? box.maxWidth : (box.maxWidth - 10) / 2,
                      child: CreateCardCategoryTile(
                        category: category,
                        selected: state.categories.contains(category),
                        onTap: () => cubit.toggleCategory(category),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
// Shared card chrome
// ---------------------------------------------------------------------------

class _RuleCard extends StatelessWidget {
  const _RuleCard({
    required this.child,
    this.title,
    this.subtitle,
    this.padding,
  });

  final Widget child;
  final String? title;
  final String? subtitle;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding ?? EdgeInsets.all(context.dsW(16)),
    decoration: BoxDecoration(
      color: Brand.surfaceContainer,
      borderRadius: BorderRadius.circular(context.dsR(16)),
    ),
    child: title == null && subtitle == null
        ? child
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (title != null)
                Text(
                  title!,
                  style: const TextStyle(
                    fontFamilyFallback: ['Inter'],
                    color: Brand.onSurface,
                    fontSize: 14.0,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              if (subtitle != null) ...<Widget>[
                if (title != null) SizedBox(height: context.dsH(4)),
                Text(
                  subtitle!,
                  style: TextStyle(
                    fontFamilyFallback: const ['Inter'],
                    color: Brand.onSurfaceVariant,
                    fontSize: context.dsSp(12),
                    height: 1.3,
                  ),
                ),
              ],
              SizedBox(height: context.dsH(14)),
              child,
            ],
          ),
  );
}

import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../utils/responsive.dart';

/// Bonde dropdown field matching the input-field design (translucent fill,
/// subtle border, prefix icon + chevron). Tapping opens a bottom sheet of
/// options with a check on the current selection.
///
/// The selected value is tracked internally ([value] seeds the initial
/// selection); pick one and [onChanged] fires, keeping the field usable
/// without rebuilding it from the parent.
class BondeDropdownField<T> extends StatefulWidget {
  const BondeDropdownField({
    super.key,
    required this.items,
    this.value,
    required this.hint,
    this.label,
    this.errorText,
    this.prefixIcon,
    this.onChanged,
    this.enabled = true,
    this.selectedTextStyle,
  });

  final List<DropdownMenuItem<T>> items;
  final T? value;
  final String hint;
  final String? label;
  final String? errorText;
  final IconData? prefixIcon;
  final ValueChanged<T>? onChanged;
  final bool enabled;
  final TextStyle? selectedTextStyle;

  @override
  State<BondeDropdownField<T>> createState() => _BondeDropdownFieldState<T>();
}

class _BondeDropdownFieldState<T> extends State<BondeDropdownField<T>> {
  late T? _value = widget.value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    DropdownMenuItem<T>? selected;
    for (final item in widget.items) {
      if (item.value == _value) {
        selected = item;
        break;
      }
    }
    final muted = !widget.enabled || widget.items.isEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.label case final label?) ...[
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: context.dsH(8)), // label→field gap
        ],
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: muted ? null : () => _openSheet(context),
            borderRadius: BorderRadius.circular(context.dsR(12)),
            child: Container(
              constraints: const BoxConstraints(
                minHeight: kMinInteractiveDimension,
              ),
              padding: EdgeInsets.symmetric(
                horizontal: context.dsW(12),
                vertical: context.dsH(4),
              ),
              decoration: BoxDecoration(
                color: Brand.fieldFill,
                borderRadius: BorderRadius.circular(context.dsR(12)),
                border: Border.all(color: Brand.fieldBorder, width: 1),
              ),
              child: Row(
                children: [
                  if (widget.prefixIcon case final icon?) ...[
                    Padding(
                      padding: EdgeInsets.only(right: context.dsW(12)),
                      child: Icon(
                        icon,
                        color: Brand.fieldIcon,
                        size: context.dsW(22),
                      ),
                    ),
                  ],
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: selected != null
                          ? DefaultTextStyle(
                              style:
                                  widget.selectedTextStyle ??
                                  TextStyle(
                                    color: Colors.white,
                                    fontSize: context.dsSp(16),
                                  ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              child: selected.child,
                            )
                          : Text(
                              widget.hint,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Brand.fieldHint,
                                fontSize: context.dsSp(16),
                              ),
                            ),
                    ),
                  ),
                  SizedBox(width: context.dsW(8)),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: Brand.fieldIcon,
                    size: context.dsW(24),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (widget.errorText != null) ...[
          SizedBox(height: context.dsH(6)),
          Text(
            widget.errorText!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _openSheet(BuildContext context) async {
    final selected = await showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) =>
          SafeArea(child: _optionsSheet(sheetContext, _value)),
    );
    if (selected != null && selected != _value) {
      setState(() => _value = selected);
      widget.onChanged?.call(selected);
    }
  }

  Widget _optionsSheet(BuildContext context, T? current) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(height: context.dsH(12)),
        Container(
          width: context.dsW(36),
          height: context.dsH(4),
          decoration: BoxDecoration(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(context.dsR(2)),
          ),
        ),
        Flexible(
          child: ListView.builder(
            shrinkWrap: true,
            padding: EdgeInsets.symmetric(vertical: context.dsH(8)),
            itemCount: widget.items.length,
            itemBuilder: (context, index) {
              final item = widget.items[index];
              final isSelected = item.value == current;
              return ListTile(
                title: item.child is Text
                    ? Text(
                        (item.child as Text).data ?? '',
                        style: TextStyle(
                          color: isSelected
                              ? theme.colorScheme.primary
                              : theme.colorScheme.onSurface,
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      )
                    : item.child,
                trailing: isSelected
                    ? Icon(
                        Icons.check_rounded,
                        color: theme.colorScheme.primary,
                        size: context.dsW(22),
                      )
                    : null,
                onTap: (item.value == current)
                    ? () => Navigator.of(context).pop()
                    : () => Navigator.of(context).pop(item.value),
              );
            },
          ),
        ),
      ],
    );
  }
}

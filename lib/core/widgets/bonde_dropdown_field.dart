import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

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
  });

  final List<DropdownMenuItem<T>> items;
  final T? value;
  final String hint;
  final String? label;
  final String? errorText;
  final IconData? prefixIcon;
  final ValueChanged<T>? onChanged;
  final bool enabled;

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
          const SizedBox(height: 8),
        ],
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: muted ? null : () => _openSheet(context),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              constraints: const BoxConstraints(minHeight: 50),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: Brand.fieldFill,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Brand.fieldBorder, width: 1),
              ),
              child: Row(
                children: [
                  if (widget.prefixIcon case final icon?) ...[
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Icon(icon, color: Brand.fieldIcon, size: 22),
                    ),
                  ],
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: selected != null
                          ? DefaultTextStyle(
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              child: selected.child,
                            )
                          : Text(
                              widget.hint,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Brand.fieldHint,
                                fontSize: 16,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: Brand.fieldIcon,
                    size: 24,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (widget.errorText != null) ...[
          const SizedBox(height: 6),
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
        const SizedBox(height: 12),
        Container(
          width: 36,
          height: 4,
          decoration: BoxDecoration(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        Flexible(
          child: ListView.builder(
            shrinkWrap: true,
            padding: const EdgeInsets.symmetric(vertical: 8),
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
                        size: 22,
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

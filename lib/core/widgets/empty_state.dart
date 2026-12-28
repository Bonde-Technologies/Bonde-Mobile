import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../utils/responsive.dart';
import 'bonde_heading.dart';

/// Empty-state placeholder with icon, title and optional subtitle/action.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    this.icon,
    this.illustration,
    this.action,
    this.titleStyle,
    this.subtitleStyle,
    this.padding,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  }) : assert(icon != null || illustration != null);

  final IconData? icon;
  final Widget? illustration;
  final Widget? action;
  final TextStyle? titleStyle, subtitleStyle;
  final EdgeInsetsGeometry? padding;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: padding ?? EdgeInsets.all(context.dsW(32)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            illustration ??
                Container(
                  width: context.dsR(84),
                  height: context.dsR(84),
                  decoration: const BoxDecoration(
                    color: Brand.surfaceContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    size: context.dsW(40),
                    color: Brand.onSurfaceVariant,
                  ),
                ),
            SizedBox(height: context.dsH(20)),
            BondeHeading(
              title,
              style:
                  titleStyle ??
                  theme.textTheme.titleMedium ??
                  const TextStyle(fontSize: 22),
              textAlign: TextAlign.center,
            ),
            if (subtitle != null) ...<Widget>[
              SizedBox(height: context.dsH(8)),
              Text(
                subtitle!,
                style:
                    subtitleStyle ??
                    theme.textTheme.bodyMedium?.copyWith(
                      color: Brand.onSurfaceVariant,
                    ),
                textAlign: TextAlign.center,
              ),
            ],
            if (action != null ||
                (actionLabel != null && onAction != null)) ...<Widget>[
              SizedBox(height: context.dsH(20)),
              action ??
                  FilledButton.tonal(
                    onPressed: onAction,
                    child: Text(actionLabel!),
                  ),
            ],
          ],
        ),
      ),
    );
  }
}

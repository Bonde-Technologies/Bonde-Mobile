import 'package:flutter/material.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/bonde_scaffold.dart';
import '../../../../core/widgets/error_view.dart';

class ApprovalScaffold extends StatelessWidget {
  const ApprovalScaffold({super.key, required this.title, required this.body});
  final String title;
  final Widget body;
  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    return Theme(
      data: base.copyWith(
        textTheme: base.textTheme.apply(fontFamilyFallback: const ['Inter']),
      ),
      child: BondeScaffold(title: title, body: body),
    );
  }
}

class ApprovalFailureView extends StatelessWidget {
  const ApprovalFailureView({
    super.key,
    required this.message,
    required this.onRetry,
  });
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, box) => SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: box.maxHeight),
        child: ErrorView(message: message, onRetry: onRetry),
      ),
    ),
  );
}

TextStyle approvalType(
  double size, {
  Color color = Brand.onSurface,
  FontWeight weight = FontWeight.w400,
}) => TextStyle(
  fontFamily: 'Geist',
  fontFamilyFallback: const ['Inter'],
  fontSize: size,
  color: color,
  fontWeight: weight,
);

class ApprovalButton extends StatelessWidget {
  const ApprovalButton({
    super.key,
    required this.label,
    this.onPressed,
    this.primary = false,
    this.destructive = false,
    this.pill = false,
    this.icon,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool primary, destructive, pill;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: primary
          ? Brand.primary
          : destructive
          ? const Color(0xFF321719)
          : const Color(0xFF262627),
      foregroundColor: Colors.white,
      disabledBackgroundColor: const Color(0xFF292929),
      disabledForegroundColor: Colors.white54,
      minimumSize: Size(0, primary && pill ? 56 : 44),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(pill ? 32 : 12),
        side: BorderSide(
          color: destructive ? const Color(0xFF5C2226) : Colors.transparent,
        ),
      ),
      textStyle: approvalType(
        primary && pill ? 16 : 14,
        weight: FontWeight.w600,
      ),
    ),
    child: icon == null
        ? Text(label, textAlign: TextAlign.center)
        : Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18),
              const SizedBox(width: 8),
              Flexible(child: Text(label, textAlign: TextAlign.center)),
            ],
          ),
  );
}

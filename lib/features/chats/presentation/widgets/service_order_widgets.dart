import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_palette.dart';
import '../ai_action_owner.dart';
import 'ai_checkout_widgets.dart';

String serviceStatusLabel(Object? status) => switch (status) {
  'SUCCEEDED' => 'Completed',
  'FAILED' => 'Unsuccessful',
  'PENDING' || 'PROCESSING' || 'QUEUED' => 'In progress',
  _ => 'Status unavailable',
};

String? serviceDate(BuildContext context, Object? value) {
  final date = DateTime.tryParse('$value')?.toLocal();
  if (date == null) return null;
  final locale = MaterialLocalizations.of(context);
  return '${locale.formatShortDate(date)} · ${locale.formatTimeOfDay(TimeOfDay.fromDateTime(date), alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context))}';
}

class ServiceStatusBadge extends StatelessWidget {
  const ServiceStatusBadge(this.status, {super.key});
  final Object? status;
  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'SUCCEEDED' => Brand.success,
      'FAILED' => Brand.error,
      'PENDING' || 'PROCESSING' || 'QUEUED' => Brand.primary,
      _ => Brand.onSurfaceVariant,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        serviceStatusLabel(status),
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class ServiceDetailField extends StatelessWidget {
  const ServiceDetailField(
    this.label,
    this.value, {
    super.key,
    this.emphasis = false,
    this.selectable = false,
  });
  final String label, value;
  final bool emphasis, selectable;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final stacked =
            constraints.maxWidth < 280 ||
            MediaQuery.textScalerOf(context).scale(14) > 14 * 1.3;
        final caption = Text(
          label,
          style: const TextStyle(color: Brand.onSurfaceVariant, fontSize: 12),
        );
        final style = TextStyle(
          fontFamilyFallback: const ['Inter'],
          color: Brand.onSurface,
          fontSize: emphasis ? 18 : 14,
          fontWeight: emphasis ? FontWeight.w600 : FontWeight.w500,
        );
        final content = selectable
            ? SelectableText(
                value,
                style: style,
                textAlign: stacked ? TextAlign.start : TextAlign.end,
              )
            : Text(
                value,
                style: style,
                textAlign: stacked ? TextAlign.start : TextAlign.end,
              );
        return stacked
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [caption, const SizedBox(height: 4), content],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: caption),
                  const SizedBox(width: 12),
                  Expanded(flex: 2, child: content),
                ],
              );
      },
    ),
  );
}

class ServiceReadState extends StatelessWidget {
  const ServiceReadState({
    super.key,
    required this.title,
    required this.detail,
    this.onRetry,
    this.loading = false,
    this.error = false,
  });
  final String title, detail;
  final VoidCallback? onRetry;
  final bool loading, error;
  @override
  Widget build(BuildContext context) => AiPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (loading)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: error ? Brand.error : Brand.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          detail,
          style: const TextStyle(fontSize: 14, color: Brand.onSurfaceVariant),
        ),
        if (onRetry != null) ...[
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: aiPrimaryStyle(),
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ),
        ],
      ],
    ),
  );
}

/// Cold/internal order links may have no Navigator history to pop.
Widget? serviceBackToHome(BuildContext context) {
  final router = GoRouter.maybeOf(context);
  if (Navigator.of(context).canPop() || router == null) return null;
  return IconButton(
    tooltip: 'Back to Home',
    icon: const Icon(Icons.arrow_back),
    onPressed: () {
      if (!context.mounted) return;
      final owner = AiActionOwner(context);
      try {
        if (owner.active) router.go(AppRoutes.home);
      } finally {
        owner.dispose();
      }
    },
  );
}

/// Keep the confirmation controls reachable on short/keyboard-reduced views.
TimePickerEntryMode reminderTimeEntryMode(BuildContext context) {
  final media = MediaQuery.of(context);
  final availableHeight =
      media.size.height - media.padding.vertical - media.viewInsets.bottom;
  return availableHeight < 400
      ? TimePickerEntryMode.inputOnly
      : TimePickerEntryMode.dial;
}

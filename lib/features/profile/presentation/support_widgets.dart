import 'package:flutter/material.dart';

import '../../../core/utils/date_helpers.dart';
import 'profile_widgets.dart';

String supportStatus(Object? value) => switch (value) {
  'OPEN' => 'Open',
  'PENDING' => 'Pending',
  'RESOLVED' => 'Resolved',
  _ => 'Status unavailable',
};
String? supportDate(Object? value) {
  final date = DateTime.tryParse('$value');
  return date == null ? null : DateHelpers.full(date);
}

class SupportTicketSummary extends StatelessWidget {
  const SupportTicketSummary({super.key, required this.ticket});
  final Map<String, dynamic> ticket;
  @override
  Widget build(BuildContext context) {
    final date = supportDate(ticket['createdAt']);
    final updated = supportDate(ticket['updatedAt']);
    final color = ticket['status'] == 'RESOLVED'
        ? const Color(0xFF31C48D)
        : Theme.of(context).colorScheme.primary;
    return ProfileGroup(
      title: 'Request details',
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${ticket['subject']}',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: .1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    supportStatus(ticket['status']),
                    style: TextStyle(
                      color: color,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text('Request ID', style: TextStyle(fontSize: 12)),
              const SizedBox(height: 4),
              SelectableText(
                '${ticket['id']}',
                style: const TextStyle(fontSize: 14, height: 1.5),
              ),
              if (date != null) ...[
                const SizedBox(height: 12),
                Text(
                  'Created · $date',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              if (updated != null) ...[
                const SizedBox(height: 6),
                Text(
                  'Updated · $updated',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class SupportConversation extends StatelessWidget {
  const SupportConversation({super.key, required this.messages});
  final List<Map<String, dynamic>> messages;
  @override
  Widget build(BuildContext context) => ProfileGroup(
    title: 'Conversation',
    children: [
      if (messages.isEmpty)
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'No messages in this request yet.',
            style: TextStyle(fontSize: 14, height: 1.5),
          ),
        ),
      for (var i = 0; i < messages.length; i++) ...[
        if (i > 0)
          Divider(
            height: 1,
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                switch (messages[i]['role']) {
                  'SUPPORT' => 'Bonde support',
                  'USER' => 'You',
                  _ => 'Message',
                },
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              SelectableText(
                '${messages[i]['body']}',
                style: const TextStyle(fontSize: 14, height: 1.5),
              ),
              const SizedBox(height: 8),
              Text(
                supportDate(messages[i]['createdAt']) ?? 'Date unavailable',
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    ],
  );
}

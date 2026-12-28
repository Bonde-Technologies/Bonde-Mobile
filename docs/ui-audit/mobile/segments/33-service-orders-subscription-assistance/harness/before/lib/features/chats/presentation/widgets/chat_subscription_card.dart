import 'package:flutter/material.dart';

import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/features/chats/data/chat_models.dart';
import 'package:bonde/features/chats/data/chats_repository.dart';
import 'package:bonde/features/chats/presentation/ai_action_owner.dart';
import 'package:bonde/features/chats/presentation/merchant_browser_screen.dart';
import 'package:bonde/features/chats/presentation/widgets/ai_checkout_widgets.dart';

class ChatSubscriptionCard extends StatefulWidget {
  const ChatSubscriptionCard({
    super.key,
    required this.subscription,
    required this.messageId,
    required this.repository,
  });
  final ChatSubscription subscription;
  final String messageId;
  final ChatsRepository repository;
  @override
  State<ChatSubscriptionCard> createState() => _ChatSubscriptionCardState();
}

class _ChatSubscriptionCardState extends State<ChatSubscriptionCard> {
  bool _busy = false;
  String? _notice;

  @override
  void initState() {
    super.initState();
    subscriptionReminderRevision.addListener(_reminderChanged);
  }

  void _reminderChanged() {
    if (mounted && _notice != null) setState(() => _notice = null);
  }

  @override
  void dispose() {
    subscriptionReminderRevision.removeListener(_reminderChanged);
    super.dispose();
  }

  Future<void> _remind() async {
    if (_busy) return;
    final owner = AiActionOwner(context);
    if (!owner.active) {
      owner.dispose();
      return;
    }
    setState(() => _busy = true);
    try {
      final now = DateTime.now();
      final date = await owner.navigate(
        () => showDatePicker(
          context: context,
          initialDate: now.add(const Duration(days: 30)),
          firstDate: now,
          lastDate: now.add(const Duration(days: 365)),
          helpText: 'Choose your reminder date',
        ),
      );
      if (date == null || !mounted || !owner.active) return;
      final time = await owner.navigate(
        () => showTimePicker(
          context: context,
          initialTime: const TimeOfDay(hour: 9, minute: 0),
        ),
      );
      if (time == null || !mounted || !owner.active) return;
      final due = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
      if (!due.isAfter(DateTime.now())) {
        setState(() => _notice = 'Choose a date and time in the future.');
        return;
      }
      final label =
          '${MaterialLocalizations.of(context).formatMediumDate(due)} at ${time.format(context)}';
      final confirmed = await owner.navigate(
        () => showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Schedule reminder?'),
            content: Text(
              'Remind you about ${widget.subscription.name} on $label. This will not renew, charge or cancel the subscription, and does not confirm activation.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                style: aiPrimaryStyle(),
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Schedule'),
              ),
            ],
          ),
        ),
      );
      if (confirmed != true || !owner.active) return;
      setState(() {
        _busy = true;
        _notice = null;
      });
      await widget.repository.scheduleSubscriptionReminder(
        widget.messageId,
        widget.subscription.id,
        due,
      );
      if (owner.active) {
        setState(() => _notice = 'Reminder scheduled for $label.');
      }
    } catch (error) {
      if (owner.active) {
        setState(
          () => _notice = error is ApiFailure
              ? error.message
              : 'Could not save the reminder. Please retry.',
        );
      }
    } finally {
      owner.dispose();
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final card = widget.subscription;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  switch (card.serviceId) {
                    'netflix' => Icons.live_tv,
                    'youtube-premium' => Icons.smart_display_outlined,
                    'prime-video' => Icons.ondemand_video,
                    'google-one' => Icons.cloud_outlined,
                    'microsoft-365' => Icons.description_outlined,
                    'canva-pro' => Icons.palette_outlined,
                    'adobe-creative-cloud' => Icons.design_services_outlined,
                    _ => Icons.music_note,
                  },
                  color: switch (card.serviceId) {
                    'netflix' || 'youtube-premium' => Colors.red,
                    'spotify' => Colors.green,
                    'apple-music' => Colors.pink,
                    'canva-pro' => Colors.teal,
                    'adobe-creative-cloud' => Colors.redAccent,
                    _ => Colors.lightBlue,
                  },
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    card.name,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              card.intent == 'NEW'
                  ? 'Choose a subscription plan'
                  : 'Review your existing subscription',
            ),
            Text('Account billing country: ${card.countryCode}'),
            const SizedBox(height: 8),
            const Text(
              'Confirm the current price, currency, billing period and renewal terms on the official service page.',
            ),
            const SizedBox(height: 8),
            const Text('Checkout assistance · Activation not verified'),
            if (card.handoffNote.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(card.handoffNote),
            ],
            const SizedBox(height: 12),
            FilledButton(
              style: aiPrimaryStyle(),
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  settings: RouteSettings(
                    name: '/merchant/subscription',
                    arguments: card.checkoutUrl,
                  ),
                  builder: (_) => MerchantBrowserScreen(
                    url: card.checkoutUrl,
                    merchant: card.name,
                  ),
                ),
              ),
              child: Text('Continue to ${card.name}'),
            ),
            TextButton.icon(
              onPressed: _busy ? null : _remind,
              icon: const Icon(Icons.event_outlined),
              label: Text(_busy ? 'Saving reminder…' : 'Set renewal reminder'),
            ),
            if (_notice != null) Text(_notice!),
          ],
        ),
      ),
    );
  }
}

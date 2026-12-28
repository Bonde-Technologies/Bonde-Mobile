import 'package:flutter/material.dart';
import '../../../../core/errors/api_failure.dart';
import '../../../../core/theme/app_palette.dart';
import '../../data/chat_models.dart';
import '../../data/chats_repository.dart';
import '../ai_account_scope.dart';
import '../ai_action_owner.dart';
import '../merchant_browser_screen.dart';
import '../subscription_reminders_screen.dart';
import 'ai_checkout_widgets.dart';
import 'service_order_widgets.dart';

class ChatSubscriptionCard extends StatelessWidget {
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
  Widget build(BuildContext context) => AiAccountScope(
    page: false,
    child: _ChatSubscriptionCardBody(
      subscription: subscription,
      messageId: messageId,
      repository: repository,
    ),
  );
}

class _ChatSubscriptionCardBody extends StatefulWidget {
  const _ChatSubscriptionCardBody({
    required this.subscription,
    required this.messageId,
    required this.repository,
  });
  final ChatSubscription subscription;
  final String messageId;
  final ChatsRepository repository;
  @override
  State<_ChatSubscriptionCardBody> createState() =>
      _ChatSubscriptionCardState();
}

class _ChatSubscriptionCardState extends State<_ChatSubscriptionCardBody> {
  bool _busy = false, _opening = false, _saving = false;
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
    if (!mounted || _busy || _opening) return;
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
          initialEntryMode: reminderTimeEntryMode(context),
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
          '${MaterialLocalizations.of(context).formatShortDate(due)} at ${time.format(context)}';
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
        _saving = true;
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
      if (mounted) {
        setState(() {
          _busy = false;
          _saving = false;
        });
      }
    }
  }

  Future<void> _open({bool reminders = false}) async {
    if (!mounted || _busy || _opening) return;
    final owner = AiActionOwner(context);
    if (!owner.active) {
      owner.dispose();
      return;
    }
    final card = widget.subscription;
    final lease = AiSessionLease(context);
    setState(() => _opening = true);
    try {
      await owner.navigate(
        () => Navigator.of(context).push<void>(
          MaterialPageRoute(
            settings: RouteSettings(
              name: reminders
                  ? '/subscriptions/reminders'
                  : '/merchant/subscription',
              arguments: reminders ? null : card.checkoutUrl,
            ),
            builder: (_) => AiAccountScope(
              page: true,
              lease: lease,
              child: reminders
                  ? SubscriptionRemindersScreen(repository: widget.repository)
                  : MerchantBrowserScreen(
                      url: card.checkoutUrl,
                      merchant: card.name,
                    ),
            ),
          ),
        ),
      );
    } finally {
      owner.dispose();
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final card = widget.subscription;
    return AiPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Brand.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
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
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      card.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      card.intent == 'NEW'
                          ? 'Choose a subscription plan'
                          : 'Review your existing subscription',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Brand.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Checkout assistance · Activation not verified',
            style: TextStyle(
              color: Brand.primary,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Account billing country: ${card.countryCode}',
            style: const TextStyle(fontSize: 14),
          ),
          const SizedBox(height: 8),
          const Text(
            'Confirm the current price, currency, billing period and renewal terms on the official service page.',
            style: TextStyle(fontSize: 14, color: Brand.onSurfaceVariant),
          ),
          if (card.handoffNote.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              card.handoffNote,
              style: const TextStyle(
                fontSize: 12,
                color: Brand.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton(
            style: aiPrimaryStyle(),
            onPressed: _busy || _opening ? null : _open,
            child: Text('Continue to ${card.name}'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            style: aiPrimaryStyle(),
            onPressed: _busy || _opening ? null : _remind,
            icon: const Icon(Icons.event_outlined),
            label: Text(
              _saving
                  ? 'Saving reminder…'
                  : _busy
                  ? 'Choosing reminder…'
                  : 'Set renewal reminder',
            ),
          ),
          TextButton(
            style: aiPrimaryStyle(),
            onPressed: _busy || _opening ? null : () => _open(reminders: true),
            child: const Text('Manage reminders'),
          ),
          if (_notice != null) ...[
            const SizedBox(height: 8),
            Semantics(
              liveRegion: true,
              child: Text(_notice!, style: const TextStyle(fontSize: 14)),
            ),
          ],
        ],
      ),
    );
  }
}

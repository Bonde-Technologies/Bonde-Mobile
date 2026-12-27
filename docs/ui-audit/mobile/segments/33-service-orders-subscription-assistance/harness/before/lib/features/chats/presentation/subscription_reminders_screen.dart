import 'package:flutter/material.dart';

import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'package:bonde/features/chats/data/chats_repository.dart';
import 'package:bonde/features/chats/data/subscription_catalog.dart';
import 'package:bonde/features/chats/presentation/ai_action_owner.dart';

class SubscriptionRemindersScreen extends StatefulWidget {
  const SubscriptionRemindersScreen({super.key, required this.repository});
  final ChatsRepository repository;
  @override
  State<SubscriptionRemindersScreen> createState() =>
      _SubscriptionRemindersScreenState();
}

class _SubscriptionRemindersScreenState
    extends State<SubscriptionRemindersScreen> {
  late Future<List<Map<String, dynamic>>> _reminders = widget.repository
      .subscriptionReminders();
  String? _actingId, _error;
  Future<void> _refresh() async {
    final next = widget.repository.subscriptionReminders();
    setState(() {
      _reminders = next;
      _error = null;
    });
    try {
      await next;
    } catch (_) {
      // The FutureBuilder displays the request error and keeps retry available.
    }
  }

  Future<void> _cancel(String id) async {
    if (_actingId != null) return;
    final owner = AiActionOwner(context);
    if (!owner.active) {
      owner.dispose();
      return;
    }
    setState(() {
      _actingId = id;
      _error = null;
    });
    try {
      await widget.repository.cancelSubscriptionReminder(id);
      if (owner.active) await _refresh();
    } catch (error) {
      if (owner.active) {
        setState(
          () => _error = error is ApiFailure
              ? error.message
              : 'Could not cancel the reminder. Please retry.',
        );
      }
    } finally {
      owner.dispose();
      if (mounted) setState(() => _actingId = null);
    }
  }

  @override
  Widget build(BuildContext context) => BondeScaffold(
    title: 'Subscription reminders',
    body: FutureBuilder<List<Map<String, dynamic>>>(
      future: _reminders,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                'Reminders never charge, renew or cancel a subscription. Dates are chosen by you.',
              ),
              if (_error != null) Text(_error!),
              if (snapshot.hasError)
                const Text('Could not load reminders. Pull down to retry.'),
              if (!snapshot.hasError && (snapshot.data?.isEmpty ?? true))
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('No scheduled subscription reminders.'),
                ),
              for (final reminder in snapshot.data ?? <Map<String, dynamic>>[])
                Card(
                  child: ListTile(
                    title: Text(
                      subscriptionServices[reminder['serviceId']]?.name ??
                          'Subscription',
                    ),
                    subtitle: Text(
                      '${MaterialLocalizations.of(context).formatMediumDate(DateTime.parse(reminder['dueAt'] as String).toLocal())} · ${TimeOfDay.fromDateTime(DateTime.parse(reminder['dueAt'] as String).toLocal()).format(context)} · ${reminder['countryCode']}',
                    ),
                    trailing: IconButton(
                      tooltip: 'Cancel reminder',
                      onPressed: _actingId == null
                          ? () => _cancel(reminder['id'] as String)
                          : null,
                      icon: const Icon(Icons.event_busy_outlined),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    ),
  );
}

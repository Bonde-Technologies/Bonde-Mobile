import 'package:flutter/material.dart';
import '../../../core/errors/api_failure.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/bonde_scaffold.dart';
import '../data/chats_repository.dart';
import '../data/subscription_catalog.dart';
import 'ai_account_scope.dart';
import 'ai_action_owner.dart';
import 'widgets/ai_checkout_widgets.dart';
import 'widgets/service_order_widgets.dart';

class SubscriptionRemindersScreen extends StatelessWidget {
  const SubscriptionRemindersScreen({super.key, required this.repository});
  final ChatsRepository repository;
  @override
  Widget build(BuildContext context) => AiAccountScope(
    page: true,
    child: _SubscriptionRemindersScreenBody(repository: repository),
  );
}

class _SubscriptionRemindersScreenBody extends StatefulWidget {
  const _SubscriptionRemindersScreenBody({required this.repository});
  final ChatsRepository repository;
  @override
  State<_SubscriptionRemindersScreenBody> createState() =>
      _SubscriptionRemindersScreenState();
}

class _SubscriptionRemindersScreenState
    extends State<_SubscriptionRemindersScreenBody> {
  late Future<List<Map<String, dynamic>>> _reminders = widget.repository
      .subscriptionReminders();
  String? _actingId, _error;
  Future<void> _refresh() async {
    if (!mounted) return;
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
    if (!mounted || _actingId != null) return;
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
    leading: serviceBackToHome(context),
    title: 'Reminders',
    titleStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
    body: FutureBuilder<List<Map<String, dynamic>>>(
      future: _reminders,
      builder: (context, snapshot) => RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Subscription reminders',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            const Text(
              'Reminders never charge, renew or cancel a subscription. Dates are chosen by you.',
              style: TextStyle(color: Brand.onSurfaceVariant, fontSize: 14),
            ),
            const SizedBox(height: 20),
            if (_error != null)
              ServiceReadState(
                title: 'Could not cancel reminder',
                detail: _error!,
                error: true,
              ),
            if (snapshot.connectionState == ConnectionState.waiting)
              const ServiceReadState(
                title: 'Loading reminders…',
                detail: 'Getting your scheduled subscription reminders.',
                loading: true,
              )
            else if (snapshot.hasError)
              ServiceReadState(
                title: 'Could not load reminders',
                detail:
                    'Your scheduled reminders have not changed. Try again to load them.',
                error: true,
                onRetry: _refresh,
              )
            else if (snapshot.data?.isEmpty ?? true)
              const ServiceReadState(
                title: 'No scheduled subscription reminders.',
                detail:
                    'Choose a date and time from a subscription assistance card in your conversation.',
              )
            else
              for (final reminder in snapshot.data!)
                _reminderCard(context, reminder),
          ],
        ),
      ),
    ),
  );

  Widget _reminderCard(BuildContext context, Map<String, dynamic> reminder) {
    final name =
        subscriptionServices[reminder['serviceId']]?.name ?? 'Subscription';
    final date = serviceDate(context, reminder['dueAt']);
    final acting = _actingId == reminder['id'];
    return AiPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            name,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          ServiceDetailField(
            'Reminder · local time',
            date ?? 'Date unavailable',
          ),
          ServiceDetailField('Billing country', '${reminder['countryCode']}'),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            style: aiPrimaryStyle(),
            onPressed: _actingId != null
                ? null
                : () => _cancel(reminder['id'] as String),
            icon: acting
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.event_busy_outlined),
            label: Text(acting ? 'Cancelling reminder…' : 'Cancel reminder'),
          ),
        ],
      ),
    );
  }
}

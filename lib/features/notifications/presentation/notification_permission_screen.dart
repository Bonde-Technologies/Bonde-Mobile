import 'dart:async';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/notifications/push_service.dart';
import 'package:bonde/core/notifications/push_session_sync.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/profile_preferences.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'package:bonde/core/widgets/bonde_snackbar.dart';
import 'package:bonde/features/approvals/presentation/approval_action_owner.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Optional introduction. Initialization and login never request OS permission.
class NotificationPermissionScreen extends StatefulWidget {
  const NotificationPermissionScreen({super.key});
  @override
  State<NotificationPermissionScreen> createState() => _PermissionState();
}

class _PermissionState extends State<NotificationPermissionScreen>
    with WidgetsBindingObserver {
  Completer<void>? _resume;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  void _wakeResume() {
    final resume = _resume;
    if (resume != null && !resume.isCompleted) resume.complete();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _wakeResume();
  }

  bool _requesting = false;
  String? _error;
  ApprovalActionOwner? _owner;
  Future<void> _continue() async {
    if (_requesting) return;
    var retired = false;
    final owner = _owner = ApprovalActionOwner(
      context,
      onRetired: () {
        retired = true;
        _wakeResume();
      },
    );
    if (!owner.active) {
      owner.dispose();
      return;
    }
    setState(() {
      _requesting = true;
      _error = null;
    });
    try {
      final push = getIt<PushService>();
      await push.initialize();
      if (!owner.active) return;
      final granted = await push.requestPermission();
      if (retired || !mounted) return;
      // A native dialog can return before its inactive window resumes.
      // Await that resume; paused/covered/session-retired attempts cannot continue.
      if (WidgetsBinding.instance.lifecycleState ==
          AppLifecycleState.inactive) {
        _resume = Completer<void>();
        await _resume!.future;
        _resume = null;
      }
      if (!owner.active) return;
      if (granted &&
          ProfilePreferences.instance.value['pushEnabled'] != false) {
        await getIt<PushSessionSync>().start();
      }
      if (!owner.active) return;
      if (!mounted) return;
      context.go(AppRoutes.notifications);
      if (!granted) {
        getIt<UiFeedbackService>().showSnackBar(
          'Notifications are off. You can still view your updates here. Enable notifications for Bonde in your device settings to receive alerts.',
          type: FeedbackType.warning,
        );
      }
    } catch (_) {
      if (owner.active) {
        setState(
          () => _error =
              'Unable to check notification permission. Try again, or continue without alerts.',
        );
      }
    } finally {
      owner.dispose();
      if (identical(_owner, owner)) _owner = null;
      if (mounted) setState(() => _requesting = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _wakeResume();
    _owner?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BondeScaffold(
    showBack: false,
    body: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: Color(0xFF232225),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.notifications_none_rounded,
              color: Brand.primary,
              size: 25,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Get Notified',
            style: TextStyle(
              fontFamily: 'Geist',
              fontSize: 28,
              fontWeight: FontWeight.w700,
              height: 1.28,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Get timely updates about your cards, transactions, approvals, and important account activity.',
            style: TextStyle(
              fontSize: 14,
              height: 1.5,
              color: Color(0xFFC8C8C9),
            ),
          ),
          const SizedBox(height: 28),
          const _Preview(),
          const SizedBox(height: 24),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(_error!),
            ),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                textStyle: const TextStyle(
                  fontFamily: 'Geist',
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
                backgroundColor: Brand.primary,
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 56),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                shape: const StadiumBorder(),
              ),
              onPressed: _requesting ? null : _continue,
              child: Text(
                _requesting ? 'Checking permission…' : 'Continue',
                textAlign: TextAlign.center,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: _requesting
                  ? null
                  : () => context.go(AppRoutes.notifications),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFC8C8C9),
                minimumSize: const Size(44, 48),
              ),
              child: const Text('Not Right Now'),
            ),
          ),
        ],
      ),
    ),
  );
}

class _Preview extends StatelessWidget {
  const _Preview();
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Illustration of example notification alerts',
    child: ExcludeSemantics(
      child: Center(
        child: Container(
          width: 310,
          constraints: const BoxConstraints(minHeight: 380),
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFF2C2C2E), width: 1.5),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(36)),
          ),
          child: Column(
            children: [
              Container(
                width: 76,
                height: 6,
                decoration: BoxDecoration(
                  color: const Color(0xFF2C2C2E),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              const SizedBox(height: 32),
              for (final row in [
                (
                  Icons.autorenew,
                  'Upcoming Renewal',
                  'Stay informed before your next renewal.',
                ),
                (
                  Icons.trending_up,
                  'Price Change Alert',
                  'Know when a subscription price changes.',
                ),
                (
                  Icons.shield_outlined,
                  'Security Alert',
                  'Keep track of important account activity.',
                ),
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF232225),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(row.$1, color: Colors.white, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                row.$2,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                row.$3,
                                style: const TextStyle(
                                  fontSize: 12,
                                  height: 1.4,
                                  color: Color(0xFFC8C8C9),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

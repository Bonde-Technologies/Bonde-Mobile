import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/notifications/push_service.dart';
import 'package:bonde/core/notifications/push_session_sync.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/profile_preferences.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'package:bonde/core/widgets/bonde_screen_background.dart';
import 'package:bonde/core/widgets/bonde_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Pre-prompt shown when the notification bell is tapped while system
/// notifications are disabled.
///
/// This is a *fallback*, not the primary ask: `PushSessionSync.start`
/// (see `app.dart`) already requests permission on every login, so users are
/// either granted (and the bell skips straight to the list) or disabled — in
/// which case this is where "Continue" surfaces the OS dialog again.
///
/// From a second denial onward the platform shows no dialog: `requestPermission`
/// resolves silently with `false`. "Continue" still lands on the list and, on
/// any `false`, points the user at their device settings — the same treatment
/// as a permanent denial, which is indistinguishable without an extra
/// permission package.
///
/// Both answers leave via `go`, so the pushed pre-prompt drops out of the
/// stack and the back button on the list returns to the shell, not here.
class NotificationPermissionScreen extends StatefulWidget {
  const NotificationPermissionScreen({super.key});

  @override
  State<NotificationPermissionScreen> createState() =>
      _NotificationPermissionScreenState();
}

class _NotificationPermissionScreenState
    extends State<NotificationPermissionScreen> {
  static const List<String> _benefits = <String>[
    'Balance and transaction alerts',
    'Spending the moment it happens',
    'Account security updates',
  ];

  bool _requesting = false;

  Future<void> _continue() async {
    setState(() => _requesting = true);
    final bool granted = await getIt<PushService>().requestPermission();
    if (granted && ProfilePreferences.instance.value['pushEnabled'] != false) {
      await getIt<PushSessionSync>().start();
    }
    if (!mounted) return;
    context.go(AppRoutes.notifications);
    if (!granted) {
      getIt<UiFeedbackService>().showSnackBar(
        'Notifications are off. Enable them in your device settings to hear from Bonde.',
        type: FeedbackType.warning,
      );
    }
  }

  void _skip() {
    context.go(AppRoutes.notifications);
  }

  @override
  Widget build(BuildContext context) => BondeScaffold(
    showBack: false,
    actions: <Widget>[
      TextButton(
        onPressed: _requesting ? null : _skip,
        style: TextButton.styleFrom(
          padding: EdgeInsets.symmetric(horizontal: context.dsW(16)),
        ),
        child: Text(
          'Skip',
          style: TextStyle(
            color: Brand.onSurfaceVariant,
            fontSize: context.dsSp(15),
          ),
        ),
      ),
    ],
    background: const BondeBlurBackground(),
    body: Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: context.dsW(24),
          vertical: context.dsH(24),
        ),
        child: _buildCard(context),
      ),
    ),
  );

  Widget _buildCard(BuildContext context) => Container(
    width: double.infinity,
    constraints: BoxConstraints(maxWidth: context.dsW(340)),
    padding: EdgeInsets.fromLTRB(
      context.dsW(28),
      context.dsH(36),
      context.dsW(28),
      context.dsH(24),
    ),
    decoration: BoxDecoration(
      color: Brand.primaryContainer,
      borderRadius: BorderRadius.circular(context.dsR(32)),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _buildBellTile(context),
        SizedBox(height: context.dsH(28)),
        _buildHeader(context),
        SizedBox(height: context.dsH(28)),
        _buildBullets(context),
        SizedBox(height: context.dsH(28)),
        BondeButton.primary(
          label: 'Continue',
          isLoading: _requesting,
          onPressed: _continue,
        ),
        SizedBox(height: context.dsH(4)),
        TextButton(
          onPressed: _requesting ? null : _skip,
          style: TextButton.styleFrom(
            padding: EdgeInsets.symmetric(vertical: context.dsH(8)),
          ),
          child: Text(
            'Not Right Now',
            style: TextStyle(
              color: Brand.onSurfaceVariant,
              fontSize: context.dsSp(15),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _buildBellTile(BuildContext context) => Container(
    width: context.dsW(104),
    height: context.dsW(104),
    decoration: BoxDecoration(
      color: Brand.primary,
      borderRadius: BorderRadius.circular(context.dsR(27)),
    ),
    child: Icon(
      Icons.notifications_none_rounded,
      size: context.dsW(56),
      color: Brand.onPrimary,
    ),
  );

  Widget _buildHeader(BuildContext context) => Column(
    children: <Widget>[
      Text(
        'Stay in the loop',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
          color: Brand.onSurface,
          fontSize: context.dsSp(22),
          fontWeight: FontWeight.w700,
        ),
      ),
      SizedBox(height: context.dsH(12)),
      Text(
        'Get notified about your money — approvals, payments and account alerts, straight to your device.',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Brand.onSurfaceVariant,
          fontSize: context.dsSp(14),
          height: 1.45,
        ),
      ),
    ],
  );

  Widget _buildBullets(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      for (final benefit in _benefits) ...[
        _buildBullet(context, benefit),
        SizedBox(height: context.dsH(14)),
      ],
    ],
  );

  Widget _buildBullet(BuildContext context, String text) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      Icon(Icons.check_circle, size: context.dsW(18), color: Brand.primary),
      SizedBox(width: context.dsW(10)),
      Expanded(
        child: Text(
          text,
          style: TextStyle(
            color: Brand.onSurface.withValues(alpha: 0.85),
            fontSize: context.dsSp(15),
          ),
        ),
      ),
    ],
  );
}

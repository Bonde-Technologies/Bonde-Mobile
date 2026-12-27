import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../core/di/di.dart';
import '../../../core/network/api_client.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/services/app_processing.dart';
import '../../../core/services/biometric_enrollment_recovery.dart';
import '../../../core/services/biometric_service.dart';
import '../../../core/utils/date_helpers.dart';
import '../../../core/widgets/bonde_passcode_key.dart';
import '../../../core/widgets/bonde_scaffold.dart';
import '../../../core/widgets/bonde_screen_background.dart';
import '../../../core/widgets/bonde_scrollable_body.dart';
import '../../approvals/presentation/approval_action_owner.dart';
import '../../auth/presentation/session_cubit.dart';
import '../../biometrics/presentation/biometric_enrollment_scope.dart';
import '../../passcode/data/passcode_repository.dart';
import '../data/profile_request_scope.dart';
import 'approval_settings_screen.dart';
import 'profile_preferences.dart';
import 'profile_widgets.dart';

class SecurityScreen extends StatefulWidget {
  const SecurityScreen({super.key, this.enrollment});
  final BiometricEnrollmentRecovery? enrollment;
  @override
  State<SecurityScreen> createState() => _SecurityScreenState();
}

class _SecurityScreenState extends State<SecurityScreen> {
  bool _busy = false;
  BiometricEnrollmentRecovery _enrollment(BuildContext context) =>
      widget.enrollment ??
      enrollmentFor(context, getIt<BiometricService>(), getIt<ApiClient>());

  Future<bool> _perform(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    if (_busy) return false;
    setState(() => _busy = true);
    final session = profileSession(context);
    final account = session?.state;
    final scope = ProfileRequestScope(
      () =>
          mounted &&
          session?.isClosed == false &&
          identical(session?.state, account),
    );
    try {
      await scope.run(() => AppProcessing.instance.run(action));
      scope.check();
      return true;
    } catch (e) {
      if (context.mounted) profileMessage(context, profileError(e));
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<BiometricOutcome> _confirmBiometrics(String reason) async {
    final service = getIt<BiometricService>();
    if (!await service.isBiometricAvailable()) {
      throw const FormatException(
        'Biometrics are unavailable. Add Face ID or a fingerprint in your device settings, then try again.',
      );
    }
    final outcome = await service.verification(reason: reason);
    if (!outcome.succeeded) {
      throw const FormatException(
        'Biometric confirmation was not completed. Your setting has not changed.',
      );
    }
    return outcome;
  }

  @override
  Widget build(BuildContext context) => ProfilePage(
    title: 'Security',
    load: (r) async {
      final recovery = _enrollment(context);
      return {
        ...await r.get('/profile/preferences'),
        'biometric': await getIt<BiometricService>().isBiometricEnabled(),
        'biometricPending': await recovery.pending(),
      };
    },
    builder: (context, p, r, refresh) {
      Future<bool> save(String key, dynamic value) =>
          _perform(context, () async {
            await r.patch('/profile/preferences', {key: value});
            await profilePreferencesUpdate({key: value});
            await refresh();
          });

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ProfileNotice(
            'Protect app access with biometrics. Payments still require your transaction passcode.',
            title: 'You’re in control',
            icon: 'security_user',
          ),
          if (p['biometricPending'] != null)
            ProfileNotice(
              p['biometric'] == true
                  ? 'Your existing biometric access is enabled. Finish confirming the saved setup.'
                  : 'Biometric setup is unfinished. Your passcode remains available.',
              title: 'Biometric setup needs attention',
              icon: 'biometric',
            ),
          if (p['biometricPending'] != null)
            TextButton(
              onPressed: _busy
                  ? null
                  : () => _perform(context, () async {
                      final pending =
                          p['biometricPending'] as BiometricEnrollmentPending;
                      final recovery = _enrollment(context);
                      try {
                        if (pending.enabled) {
                          final result = await _confirmBiometrics(
                            'Resume biometric setup on Bonde',
                          );
                          if (!context.mounted) return;
                          await recovery.enable(result);
                        } else {
                          await recovery.disable();
                        }
                      } finally {
                        await refresh();
                      }
                    }),
              child: Text(
                (p['biometricPending'] as BiometricEnrollmentPending).enabled
                    ? 'Resume Setup'
                    : 'Retry Sync',
              ),
            ),
          ProfileGroup(
            title: 'App access',
            children: [
              ProfileTile(
                'Biometric access',
                icon: 'biometric',
                subtitle: 'Use Face ID or fingerprint to unlock Bonde',
                trailing: ProfileSwitch(
                  value: p['biometric'] == true,
                  onChanged: _busy
                      ? null
                      : (value) => _perform(context, () async {
                          final recovery = _enrollment(context);
                          try {
                            if (value) {
                              final result = await _confirmBiometrics(
                                'Enable biometric access to Bonde',
                              );
                              if (!context.mounted) return;
                              await recovery.enable(result);
                            } else {
                              await recovery.disable();
                            }
                          } finally {
                            await refresh();
                          }
                        }),
                ),
              ),
              ProfileTile(
                'Change password',
                icon: 'key',
                subtitle: 'Update your sign-in password',
                onTap: () =>
                    profilePush<void>(context, '/app/profile/password'),
              ),
              ProfileTile(
                'Auto-lock',
                icon: 'clock',
                subtitle: 'Lock after inactivity',
                value: autoLockLabel(p['autoLockSeconds'] as int? ?? 60),
                onTap: () => profileSheet<void>(
                  context,
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const ProfileCopy('Auto-lock', heading: true),
                      for (final seconds in [0, 30, 60, 120, 300])
                        ProfileTile(
                          autoLockLabel(seconds),
                          trailing: p['autoLockSeconds'] == seconds
                              ? const Icon(
                                  Icons.check,
                                  color: Colors.deepOrange,
                                )
                              : null,
                          onTap: () async {
                            final saved = await save(
                              'autoLockSeconds',
                              seconds,
                            );
                            if (saved && context.mounted) {
                              Navigator.pop(context);
                            }
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          ProfileGroup(
            title: 'Wallet protection',
            children: [
              ProfileTile(
                'Transaction passcode',
                icon: 'security',
                subtitle: 'Change your 4-digit approval passcode',
                onTap: () =>
                    profilePush<void>(context, '/app/profile/passcode'),
              ),
              ProfileTile(
                'Biometric approvals',
                icon: 'user_security',
                subtitle:
                    'Extra device confirmation; your passcode is still required',
                trailing: ValueListenableBuilder<Map<String, dynamic>>(
                  valueListenable: ProfilePreferences.instance,
                  builder: (context, settings, _) => ProfileSwitch(
                    value: settings['biometricApprovals'] == true,
                    onChanged: _busy
                        ? null
                        : (value) => _perform(context, () async {
                            if (value) {
                              await _confirmBiometrics(
                                'Enable biometric transaction approvals',
                              );
                            }
                            await profileLocal('biometricApprovals', value);
                          }),
                  ),
                ),
              ),
              ProfileTile(
                'Devices & sessions',
                icon: 'devices',
                subtitle: 'Review where you’re signed in',
                onTap: () =>
                    profilePush<void>(context, '/app/profile/sessions'),
              ),
            ],
          ),
          ProfileGroup(
            title: 'Purchase rules',
            children: [
              ProfileTile(
                'Purchase approvals',
                icon: 'security',
                subtitle: 'Review large purchases and new merchants',
                onTap: () => profileNavigate<void>(
                  context,
                  () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => const ApprovalSettingsScreen(),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const ProfileGroup(
            title: 'Account alerts',
            children: [
              ProfileTile(
                'Security alerts',
                icon: 'notification',
                subtitle: 'New logins and suspicious activity',
                value: 'Always on',
              ),
            ],
          ),
          const ProfileCopy(
            'Security alerts can’t be disabled. Your passcode is still required when biometrics are unavailable or a sensitive change needs confirmation.',
          ),
        ],
      );
    },
  );
}

String autoLockLabel(int seconds) => seconds == 0
    ? 'Immediately on leaving the app'
    : seconds < 60
    ? '$seconds seconds'
    : '${seconds ~/ 60} minute${seconds == 60 ? '' : 's'}';

class PasswordScreen extends StatefulWidget {
  const PasswordScreen({super.key});
  @override
  State<PasswordScreen> createState() => _PasswordScreenState();
}

class _PasswordScreenState extends State<PasswordScreen> {
  final current = TextEditingController(),
      password = TextEditingController(),
      confirm = TextEditingController();
  bool busy = false;

  Future<void> _recoverPassword() async {
    final confirmed = await profileNavigate(
      context,
      () => showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Reset your password?'),
          content: const Text(
            'You’ll be signed out to verify your email and choose a new password.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Continue'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    final router = GoRouter.of(context);
    final session = context.read<SessionCubit>();
    setState(() => busy = true);
    try {
      await AppProcessing.instance.run(session.logout);
      router.go(AppRoutes.forgotPassword);
    } catch (e) {
      if (mounted) profileMessage(context, profileError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    current.dispose();
    password.dispose();
    confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ProfilePage(
    title: 'Change password',
    load: (r) async => {},
    builder: (context, p, r, refresh) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ProfileCopy('Keep your account secure', heading: true),
        const ProfileCopy(
          'Choose a unique password you don’t use for any other account.',
        ),
        BondeTextField.password(controller: current, label: 'Current password'),
        Align(
          alignment: Alignment.centerLeft,
          child: ProfileButton.text(
            onPressed: busy ? null : _recoverPassword,
            label: 'Forgot current password?',
          ),
        ),
        BondeTextField.password(controller: password, label: 'New password'),
        SizedBox(height: context.dsH(16)),
        BondeTextField.password(
          controller: confirm,
          label: 'Confirm new password',
        ),
        SizedBox(height: context.dsH(16)),
        ProfileGroup(
          title: 'Password requirements',
          children: [
            ListenableBuilder(
              listenable: Listenable.merge([password, confirm]),
              builder: (context, _) => Column(
                children: [
                  ProfileCheckRow(
                    'At least 12 characters',
                    satisfied: password.text.length >= 12,
                  ),
                  ProfileCheckRow(
                    'New passwords match',
                    satisfied:
                        password.text.isNotEmpty &&
                        password.text == confirm.text,
                  ),
                ],
              ),
            ),
          ],
        ),
        const ProfileCopy(
          'Updating your password signs out other sessions. You’ll remain signed in on this device.',
        ),
        ProfileButton.primary(
          borderRadius: 28,
          isLoading: busy,
          onPressed: () async {
            if (current.text.isEmpty ||
                password.text.length < 12 ||
                password.text != confirm.text) {
              profileMessage(
                context,
                'Enter your current password and matching new passwords of at least 12 characters.',
              );
              return;
            }
            setState(() => busy = true);
            try {
              await r.post('/auth/change-password', {
                'currentPassword': current.text,
                'newPassword': password.text,
              });
              current.clear();
              password.clear();
              confirm.clear();
              if (context.mounted) {
                profileMessage(context, 'Password updated.');
                context.pop();
              }
            } catch (e) {
              if (context.mounted) profileMessage(context, profileError(e));
            } finally {
              if (mounted) setState(() => busy = false);
            }
          },
          label: 'Update password',
        ),
      ],
    ),
  );
}

/// Sensitive actions use a real server-verified PIN. No PIN is persisted.
class ProfilePasscode extends StatefulWidget {
  const ProfilePasscode({
    super.key,
    required this.onSubmit,
    this.fullScreen = false,
    this.title = 'Enter Passcode',
    this.subtitle = 'Passcode is required to complete the transaction',
  });
  final Future<void> Function(String) onSubmit;
  final String title, subtitle;
  final bool fullScreen;
  @override
  State<ProfilePasscode> createState() => _ProfilePasscodeState();
}

class _ProfilePasscodeState extends State<ProfilePasscode> {
  late final lease = ApprovalSessionLease(context);
  StreamSubscription<dynamic>? subscription;
  bool retired = false;
  @override
  void initState() {
    super.initState();
    subscription = lease.changes?.listen((_) {
      if (!lease.active && mounted) {
        setState(() {
          retired = true;
          pin = '';
        });
      }
    });
  }

  @override
  void dispose() {
    subscription?.cancel();
    pin = '';
    super.dispose();
  }

  String pin = '', error = '';
  bool busy = false;
  Future<void> digit(String digit) async {
    if (busy || pin.length == 4 || retired || !lease.active) return;
    setState(() => pin += digit);
    if (pin.length == 4) {
      setState(() => busy = true);
      try {
        await runProfileAction(
          context,
          () => AppProcessing.instance.run(() => widget.onSubmit(pin)),
        );
      } catch (e) {
        if (mounted) setState(() => error = profileError(e));
      } finally {
        if (mounted) {
          setState(() {
            pin = '';
            busy = false;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (retired || !lease.active) {
      return const SingleChildScrollView(
        child: ProfileNotice(
          'Your session changed. Reopen this screen to continue.',
        ),
      );
    }
    final keypad = Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (final row in [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
          ['', '0', '⌫'],
        ])
          Padding(
            padding: EdgeInsets.only(bottom: context.dsH(12)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: row
                  .map(
                    (key) => key.isEmpty
                        ? SizedBox(width: context.dsR(64))
                        : Semantics(
                            label: key == '⌫' ? 'Delete digit' : key,
                            button: true,
                            child: BondePasscodeKey(
                              size: 64,
                              onTap: busy
                                  ? null
                                  : () => key == '⌫'
                                        ? setState(
                                            () => pin = pin.isEmpty
                                                ? ''
                                                : pin.substring(
                                                    0,
                                                    pin.length - 1,
                                                  ),
                                          )
                                        : digit(key),
                              child: key == '⌫'
                                  ? Icon(
                                      Icons.backspace_rounded,
                                      size: context.dsR(22),
                                    )
                                  : Text(
                                      key,
                                      style: TextStyle(
                                        fontSize: context.dsSp(24),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                            ),
                          ),
                  )
                  .toList(),
            ),
          ),
      ],
    );
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.fullScreen) SizedBox(height: context.dsH(40)),
        Center(child: ProfileCopy(widget.title, heading: true)),
        Text(
          widget.subtitle,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: context.dsSp(12),
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        SizedBox(height: context.dsH(16)),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            4,
            (i) => Container(
              margin: EdgeInsets.all(context.dsR(10)),
              width: context.dsR(12),
              height: context.dsR(12),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: pin.length > i ? Colors.deepOrange : Colors.transparent,
                border: Border.all(
                  color: pin.length > i
                      ? Colors.deepOrange
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
        if (error.isNotEmpty) ProfileCopy(error),
        if (busy) const ProfileCopy('Verifying…'),
        SizedBox(height: context.dsH(widget.fullScreen ? 48 : 20)),
        if (widget.fullScreen)
          SizedBox(height: context.dsH(360), child: keypad)
        else
          keypad,
      ],
    );
    if (!widget.fullScreen) return content;
    return BondeScrollableBody(
      padding: EdgeInsets.all(context.dsW(20)),
      child: IntrinsicHeight(child: content),
    );
  }
}

class ChangePasscodeScreen extends StatefulWidget {
  const ChangePasscodeScreen({super.key});
  @override
  State<ChangePasscodeScreen> createState() => _ChangePasscodeScreenState();
}

class _ChangePasscodeScreenState extends State<ChangePasscodeScreen> {
  int step = 0;
  String current = '', next = '';
  @override
  void dispose() {
    current = '';
    next = '';
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BondeScaffold(
    title: '',
    toolbarHeight: context.dsH(76),
    background: Theme.of(context).brightness == Brightness.dark
        ? const BondeBlurBackground()
        : null,
    body: ProfilePasscode(
      key: ValueKey(step),
      fullScreen: true,
      title: [
        'Enter Passcode',
        'Create New Passcode',
        'Confirm Passcode',
      ][step],
      subtitle: [
        'Enter your current passcode to change it',
        'Choose a 4-digit passcode to secure your account',
        'Re-enter your 4-digit passcode',
      ][step],
      onSubmit: (pin) async {
        final repository = getIt<PasscodeRepository>();
        if (step == 0) {
          await repository.validate(pin, cancelToken: profileAction?.cancel);
          ProfileRequestScope.current?.check();
          if (mounted) {
            setState(() {
              current = pin;
              step = 1;
            });
          }
        } else if (step == 1) {
          if (pin == current) {
            throw const FormatException('Choose a different passcode.');
          }
          setState(() {
            next = pin;
            step = 2;
          });
        } else {
          if (pin != next) {
            throw const FormatException('Passcodes do not match.');
          }
          await repository.update(
            currentPasscode: current,
            newPasscode: pin,
            cancelToken: profileAction?.cancel,
          );
          ProfileRequestScope.current?.check();
          current = '';
          next = '';
          if (context.mounted) {
            profileMessage(context, 'Transaction passcode updated.');
            context.pop();
          }
        }
      },
    ),
  );
}

class SessionsScreen extends StatelessWidget {
  const SessionsScreen({super.key});
  @override
  Widget build(BuildContext context) => ProfilePage(
    title: 'Devices & sessions',
    load: (r) => r.get('/auth/sessions'),
    footer: (context, p, r, refresh) {
      final sessions = (p['sessions'] as List? ?? [])
          .cast<Map<String, dynamic>>();
      return ProfileButton.primary(
        onPressed: sessions.any((s) => s['current'] != true)
            ? () async {
                try {
                  await r.delete('/auth/sessions');
                  await refresh();
                } catch (e) {
                  if (context.mounted) {
                    profileMessage(context, profileError(e));
                  }
                }
              }
            : null,
        borderRadius: 28,
        label: 'Sign out of other devices',
      );
    },
    builder: (context, p, r, refresh) {
      final sessions = (p['sessions'] as List? ?? [])
          .cast<Map<String, dynamic>>();
      String activity(Map<String, dynamic> session) {
        final date = DateTime.tryParse(
          '${session['lastUsedAt'] ?? session['createdAt']}',
        );
        return date == null
            ? 'Last active: Unknown'
            : 'Last active: ${DateHelpers.relative(date.toLocal())}';
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ProfileCopy(
            'Only keep devices you recognize. Signing out of a session removes its access to Bonde.',
          ),
          ProfileGroup(
            title: 'This device',
            children: [
              if (!sessions.any((s) => s['current'] == true))
                const ProfileTile(
                  'Current device',
                  icon: 'phone',
                  subtitle:
                      'You’re signed in here. Device details are unavailable.',
                  value: 'Current',
                ),
              for (final s in sessions.where((s) => s['current'] == true))
                ProfileTile(
                  profileDeviceName(s['userAgent'], current: true),
                  icon: 'phone',
                  subtitle: 'Bonde app · Active now',
                  value: 'Current',
                ),
            ],
          ),
          ProfileGroup(
            title: 'Other sessions',
            children: [
              if (sessions.every((s) => s['current'] == true))
                const ProfileTile('No other signed-in devices'),
              for (final s in sessions.where((s) => s['current'] != true))
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ProfileTile(
                      profileDeviceName(s['userAgent']),
                      icon: 'phone',
                      subtitle: activity(s),
                      trailing: const Icon(Icons.chevron_right, size: 18),
                    ),
                    Padding(
                      padding: EdgeInsets.only(left: context.dsW(44)),
                      child: TextButton(
                        onPressed: () async {
                          try {
                            await r.delete('/auth/sessions/${s['id']}');
                            await refresh();
                          } catch (e) {
                            if (context.mounted) {
                              profileMessage(context, profileError(e));
                            }
                          }
                        },
                        child: const Text('Sign out this session'),
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const ProfileNotice(
            'Sign it out, then change your password. Contact support if you notice wallet activity you didn’t approve.',
            title: 'Don’t recognize a device?',
            icon: 'security_user',
          ),
          const ProfileCopy(
            'Device names may be approximate. Security alerts notify you when a new device signs in.',
          ),
        ],
      );
    },
  );
}

/// Friendly, conservative labels; never expose raw request headers as names.
String profileDeviceName(Object? raw, {bool current = false}) {
  final agent = '$raw'.toLowerCase();
  if (agent.contains('iphone')) return 'iPhone';
  if (agent.contains('ipad')) return 'iPad';
  if (agent.contains('android')) return 'Android device';
  if (agent.contains('windows')) return 'Windows device';
  if (agent.contains('macintosh') || agent.contains('mac os')) return 'Mac';
  if (agent.contains('linux')) return 'Linux device';
  return current ? 'Current device' : 'Other device';
}

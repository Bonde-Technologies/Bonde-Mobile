import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/di.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/services/app_processing.dart';
import '../../../core/services/biometric_service.dart';
import '../../../core/widgets/bonde_passcode_key.dart';
import '../../auth/presentation/session_cubit.dart';
import '../../passcode/data/passcode_repository.dart';
import 'profile_preferences.dart';
import 'profile_widgets.dart';

class SecurityScreen extends StatefulWidget {
  const SecurityScreen({super.key});
  @override
  State<SecurityScreen> createState() => _SecurityScreenState();
}

class _SecurityScreenState extends State<SecurityScreen> {
  bool _busy = false;

  Future<bool> _perform(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    if (_busy) return false;
    setState(() => _busy = true);
    try {
      await AppProcessing.instance.run(action);
      return true;
    } catch (e) {
      if (context.mounted) profileMessage(context, profileError(e));
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmBiometrics(String reason) async {
    final service = getIt<BiometricService>();
    if (!await service.isBiometricAvailable()) {
      throw const FormatException(
        'Biometrics are unavailable. Add Face ID or a fingerprint in your device settings, then try again.',
      );
    }
    if (!await service.authenticate(reason: reason)) {
      throw const FormatException(
        'Biometric confirmation was not completed. Your setting has not changed.',
      );
    }
  }

  @override
  Widget build(BuildContext context) => ProfilePage(
    title: 'Security',
    load: (r) async => {
      ...await r.get('/profile/preferences'),
      'biometric': await getIt<BiometricService>().isBiometricEnabled(),
    },
    builder: (context, p, r, refresh) {
      Future<bool> save(String key, dynamic value) =>
          _perform(context, () async {
            await r.patch('/profile/preferences', {key: value});
            await ProfilePreferences.instance.update({key: value});
            await refresh();
          });

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ProfileNotice(
            'You’re in control. Keep your account and wallet protected with the security settings below.',
          ),
          ProfileGroup(
            title: 'App access',
            children: [
              ProfileTile(
                'Biometric access',
                icon: 'biometric',
                subtitle: 'Use Face ID or fingerprint to unlock Bonde',
                trailing: Switch.adaptive(
                  value: p['biometric'] == true,
                  onChanged: _busy
                      ? null
                      : (value) => _perform(context, () async {
                          if (value) {
                            await _confirmBiometrics(
                              'Enable biometric access to Bonde',
                            );
                          }
                          await getIt<BiometricService>().setBiometricEnabled(
                            value,
                          );
                          await refresh();
                        }),
                ),
              ),
              ProfileTile(
                'Change password',
                icon: 'key',
                onTap: () => context.push('/app/profile/password'),
              ),
              ProfileTile(
                'Auto-lock',
                icon: 'clock',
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
                icon: 'padlock',
                subtitle: 'Change your 4-digit transaction passcode',
                onTap: () => context.push('/app/profile/passcode'),
              ),
              ProfileTile(
                'Biometric approvals',
                icon: 'security_user',
                subtitle:
                    'Confirm your identity with biometrics before entering your transaction passcode',
                trailing: ValueListenableBuilder<Map<String, dynamic>>(
                  valueListenable: ProfilePreferences.instance,
                  builder: (context, settings, _) => Switch.adaptive(
                    value: settings['biometricApprovals'] == true,
                    onChanged: _busy
                        ? null
                        : (value) => _perform(context, () async {
                            if (value) {
                              await _confirmBiometrics(
                                'Enable biometric transaction approvals',
                              );
                            }
                            await ProfilePreferences.instance.local(
                              'biometricApprovals',
                              value,
                            );
                          }),
                  ),
                ),
              ),
              ProfileTile(
                'Devices & sessions',
                icon: 'devices',
                onTap: () => context.push('/app/profile/sessions'),
              ),
            ],
          ),
          const ProfileGroup(
            title: 'Account alerts',
            children: [
              ProfileTile(
                'Security alerts',
                icon: 'user_security',
                value: 'Always on',
              ),
            ],
          ),
          const ProfileCopy(
            'Critical account and security alerts always stay on to help protect your wallet.',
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
    final confirmed = await showDialog<bool>(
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
        const ProfileCopy(
          'Choose a strong password to keep your account secure.',
        ),
        BondeTextField.password(controller: current, label: 'Current password'),
        Align(
          alignment: Alignment.centerRight,
          child: BondeButton.text(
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
        const ProfileCopy(
          'Use at least 12 characters. Your passwords must match.',
        ),
        const ProfileNotice(
          'Updating your password signs out your other sessions. You’ll stay signed in on this device.',
        ),
        BondeButton.primary(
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
    this.title = 'Enter passcode',
  });
  final Future<void> Function(String) onSubmit;
  final String title;
  @override
  State<ProfilePasscode> createState() => _ProfilePasscodeState();
}

class _ProfilePasscodeState extends State<ProfilePasscode> {
  String pin = '', error = '';
  bool busy = false;
  Future<void> digit(String digit) async {
    if (busy || pin.length == 4) return;
    setState(() => pin += digit);
    if (pin.length == 4) {
      setState(() => busy = true);
      try {
        await AppProcessing.instance.run(() => widget.onSubmit(pin));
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
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      ProfileCopy(widget.title, heading: true),
      const ProfileCopy('Enter your 4-digit transaction passcode'),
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
              color: pin.length > i
                  ? Colors.deepOrange
                  : Theme.of(context).colorScheme.outline,
            ),
          ),
        ),
      ),
      if (error.isNotEmpty) ProfileCopy(error),
      if (busy) const ProfileCopy('Verifying…'),
      SizedBox(height: context.dsH(20)),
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
                            child: Text(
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
  Widget build(BuildContext context) => ProfilePage(
    title: 'Transaction passcode',
    load: (r) async => {},
    builder: (context, p, r, refresh) => ProfilePasscode(
      key: ValueKey(step),
      title: [
        'Enter passcode',
        'Create new passcode',
        'Confirm passcode',
      ][step],
      onSubmit: (pin) async {
        final repository = getIt<PasscodeRepository>();
        if (step == 0) {
          await repository.validate(pin);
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
          await repository.update(currentPasscode: current, newPasscode: pin);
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
    builder: (context, p, r, refresh) {
      final sessions = (p['sessions'] as List? ?? [])
          .cast<Map<String, dynamic>>();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ProfileNotice(
            'Don’t recognize a device? Sign it out and change your password. Existing access expires shortly; signed-out sessions cannot renew access.',
          ),
          ProfileGroup(
            title: 'This device',
            children: [
              for (final s in sessions.where((s) => s['current'] == true))
                ProfileTile(
                  '${s['userAgent'] ?? 'Current device'}',
                  icon: 'devices',
                  subtitle: 'Last active: ${s['lastUsedAt'] ?? s['createdAt']}',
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
                ProfileTile(
                  '${s['userAgent'] ?? 'Other device'}',
                  icon: 'devices',
                  subtitle: 'Last active: ${s['lastUsedAt'] ?? s['createdAt']}',
                  trailing: IconButton(
                    tooltip: 'Sign out this session',
                    icon: const Icon(Icons.logout),
                    onPressed: () async {
                      try {
                        await r.api.delete<dynamic>(
                          '/auth/sessions/${s['id']}',
                        );
                        await refresh();
                      } catch (e) {
                        if (context.mounted) {
                          profileMessage(context, profileError(e));
                        }
                      }
                    },
                  ),
                ),
            ],
          ),
          BondeButton.outlined(
            onPressed: sessions.any((s) => s['current'] != true)
                ? () async {
                    try {
                      await r.api.delete<dynamic>('/auth/sessions');
                      await refresh();
                    } catch (e) {
                      if (context.mounted) {
                        profileMessage(context, profileError(e));
                      }
                    }
                  }
                : null,
            label: 'Sign out of other devices',
          ),
        ],
      );
    },
  );
}

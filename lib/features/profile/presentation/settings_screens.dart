import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../core/di/di.dart';
import '../../../core/notifications/push_session_sync.dart';
import '../../../core/services/app_processing.dart';
import '../../../core/theme/theme_cubit.dart';
import 'profile_preferences.dart';
import 'profile_widgets.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) => ProfilePage(
    title: 'Settings',
    load: (r) async => {},
    builder: (context, p, r, refresh) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ProfileCopy(
          'Manage your preferences and keep your account just the way you like it.',
        ),
        ProfileGroup(
          children: [
            for (final row in [
              ('Security', 'security', 'security'),
              ('Notifications', 'notification', 'notifications'),
              ('Appearance & display', 'appearance', 'appearance'),
              ('Language & region', 'global_search', 'language'),
            ])
              ProfileTile(
                row.$1,
                icon: row.$2,
                onTap: () => context.push('/app/profile/${row.$3}'),
              ),
          ],
        ),
        const ProfileCopy(
          'Some sensitive changes may require you to confirm your identity.',
        ),
      ],
    ),
  );
}

class PreferencesScreen extends StatelessWidget {
  const PreferencesScreen({super.key, required this.section});
  final String section;
  @override
  Widget build(BuildContext context) => ProfilePage(
    title: switch (section) {
      'notifications' => 'Notifications',
      'appearance' => 'Appearance & display',
      _ => 'Language & region',
    },
    load: (r) async {
      final p = await r.get('/profile/preferences');
      await ProfilePreferences.instance.update(p);
      return p;
    },
    builder: (context, p, r, refresh) {
      Future<void> save(String key, dynamic value) =>
          AppProcessing.instance.run(() async {
            try {
              await r.patch('/profile/preferences', {key: value});
              await ProfilePreferences.instance.update({key: value});
              if (context.mounted && key == 'theme') {
                context.read<ThemeCubit>().setMode(value as String);
              }
              await refresh();
            } catch (e) {
              if (context.mounted) profileMessage(context, profileError(e));
            }
          });

      Widget toggle(String title, String key, {String? description}) =>
          ProfileTile(
            title,
            subtitle: description,
            trailing: Switch.adaptive(
              value: p[key] == true,
              onChanged: (value) => save(key, value),
            ),
          );
      return switch (section) {
        'notifications' => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const ProfileCopy('Choose the updates you want to receive.'),
            ProfileGroup(
              title: 'Channels',
              children: [
                ValueListenableBuilder<Map<String, dynamic>>(
                  valueListenable: ProfilePreferences.instance,
                  builder: (context, local, _) => ProfileTile(
                    'Push on this device',
                    icon: 'notification',
                    trailing: Switch.adaptive(
                      value: local['pushEnabled'] != false,
                      onChanged: (value) =>
                          AppProcessing.instance.run(() async {
                            try {
                              await ProfilePreferences.instance.local(
                                'pushEnabled',
                                value,
                              );
                              if (value) {
                                await getIt<PushSessionSync>().start();
                              } else {
                                await getIt<PushSessionSync>().stop();
                              }
                            } catch (e) {
                              if (context.mounted) {
                                profileMessage(context, profileError(e));
                              }
                            }
                          }),
                    ),
                  ),
                ),
                toggle('Email notifications', 'emailNotifications'),
              ],
            ),
            ProfileGroup(
              title: 'Activity updates',
              children: [
                toggle('Approval alerts', 'approvalAlerts'),
                toggle('Transaction updates', 'transactionUpdates'),
                toggle('Spending alerts', 'spendingAlerts'),
                toggle('Renewal reminders', 'renewalReminders'),
              ],
            ),
            const ProfileGroup(
              title: 'Security',
              children: [
                ProfileTile(
                  'Critical security alerts',
                  icon: 'security',
                  value: 'Always on',
                ),
              ],
            ),
            ProfileGroup(
              title: 'Optional updates',
              children: [toggle('Product news & offers', 'productNews')],
            ),
            const ProfileCopy(
              'Your device notification permission must also be enabled. Critical security emails are always sent.',
            ),
          ],
        ),
        'appearance' => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ProfileGroup(
              title: 'Theme',
              children: [
                for (final e in {
                  'system': 'Use system setting',
                  'light': 'Light',
                  'dark': 'Dark',
                }.entries)
                  ProfileTile(
                    e.value,
                    trailing: Icon(
                      p['theme'] == e.key
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color: p['theme'] == e.key ? Colors.deepOrange : null,
                      size: context.dsR(22),
                    ),
                    onTap: () => save('theme', e.key),
                  ),
              ],
            ),
            ProfileGroup(
              title: 'Privacy',
              children: [
                toggle(
                  'Hide balances by default',
                  'hideBalances',
                  description:
                      'Keep your wallet balances hidden until you reveal them.',
                ),
              ],
            ),
          ],
        ),
        _ => const SizedBox.shrink(),
      };
    },
  );
}

class LanguageRegionScreen extends StatefulWidget {
  const LanguageRegionScreen({super.key});
  @override
  State<LanguageRegionScreen> createState() => _LanguageRegionScreenState();
}

class _LanguageRegionScreenState extends State<LanguageRegionScreen> {
  Map<String, dynamic>? draft;
  bool busy = false;
  @override
  Widget build(BuildContext context) => ProfilePage(
    title: 'Language & region',
    load: (r) => r.get('/profile/preferences'),
    builder: (context, p, r, refresh) {
      draft ??= {
        for (final key in ['language', 'region', 'dateFormat', 'timeZone'])
          key: p[key],
      };
      Widget choice(String title, String key, Map<String, String> options) =>
          ProfileTile(
            title,
            value: options['${draft![key]}'] ?? '${draft![key]}',
            onTap: () => profileSheet<void>(
              context,
              Column(
                children: [
                  ProfileCopy(title, heading: true),
                  for (final e in options.entries)
                    ProfileTile(
                      e.value,
                      trailing: draft![key] == e.key
                          ? const Icon(Icons.check, color: Colors.deepOrange)
                          : null,
                      onTap: () {
                        setState(() => draft![key] = e.key);
                        Navigator.pop(context);
                      },
                    ),
                ],
              ),
            ),
          );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ProfileGroup(
            title: 'Language',
            children: [
              choice('App language', 'language', {
                'en': 'English',
                'device': 'Use device language (English fallback)',
              }),
            ],
          ),
          ProfileGroup(
            title: 'Regional preferences',
            children: [
              choice('Region', 'region', {
                'NG': 'Nigeria',
                'GB': 'United Kingdom',
                'US': 'United States',
                'CA': 'Canada',
              }),
              choice('Date format', 'dateFormat', {
                'd MMM yyyy': 'DD MMM YYYY',
                'dd/MM/yyyy': 'DD/MM/YYYY',
                'MM/dd/yyyy': 'MM/DD/YYYY',
                'yyyy-MM-dd': 'YYYY-MM-DD',
              }),
              choice('Time zone', 'timeZone', {
                'device': 'Use device time zone',
                'UTC': 'UTC',
                'Africa/Lagos': 'Africa/Lagos',
              }),
            ],
          ),
          const ProfileCopy(
            'These preferences only affect display. Your legal country, wallet currency and identity details stay the same.',
          ),
          BondeButton.primary(
            borderRadius: 28,
            isLoading: busy,
            onPressed: () async {
              setState(() => busy = true);
              try {
                await r.patch('/profile/preferences', draft!);
                await ProfilePreferences.instance.update(draft!);
                await refresh();
                if (context.mounted) {
                  profileMessage(context, 'Preferences saved.');
                }
              } catch (e) {
                if (context.mounted) profileMessage(context, profileError(e));
              } finally {
                if (mounted) setState(() => busy = false);
              }
            },
            label: 'Save preferences',
          ),
        ],
      );
    },
  );
}

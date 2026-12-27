import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/notifications/push_session_sync.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/app_processing.dart';
import 'package:bonde/core/theme/theme_cubit.dart';
import 'package:bonde/features/profile/presentation/card_funding_limit_screen.dart';
import 'package:bonde/features/profile/presentation/profile_preferences.dart';
import 'before-profile_widgets.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) => ProfilePage(
    title: 'Settings',
    load: (r) => r.get('/profile/preferences'),
    builder: (context, p, r, refresh) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ProfileCopy(
          'Make Bonde work your way. Manage your wallet, preferences and account.',
        ),
        ProfileGroup(
          title: 'Your preferences',
          children: [
            for (final row in [
              (
                'Security',
                'security',
                'security',
                'Biometrics, passcode and devices',
              ),
              (
                'Notifications',
                'notification',
                'notifications',
                'Approvals, spending and renewals',
              ),
              (
                'Appearance & display',
                'appearance',
                'appearance',
                'Theme and balance visibility',
              ),
              (
                'Language & region',
                'global_search',
                'language',
                'Language, region, dates and time zone',
              ),
            ])
              ProfileTile(
                row.$1,
                icon: row.$2,
                subtitle: row.$3 == 'language'
                    ? '${p['language'] == 'en' ? 'English' : p['language'] ?? 'Device language'} · ${p['region'] ?? 'NG'}'
                    : row.$4,
                onTap: () =>
                    profilePush<void>(context, '/app/profile/${row.$3}'),
              ),
          ],
        ),
        ProfileGroup(
          title: 'Wallet & account',
          children: [
            ProfileTile(
              'Card balance limit',
              iconData: Icons.credit_card_outlined,
              subtitle: 'One maximum balance for each virtual card',
              onTap: () => profileNavigate<void>(
                context,
                () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => const CardFundingLimitScreen(),
                  ),
                ),
              ),
            ),
            ProfileTile(
              'Saved addresses',
              iconData: Icons.place_outlined,
              subtitle: 'Manage your delivery address',
              onTap: () => profilePush<void>(context, AppRoutes.savedAddresses),
            ),
            ProfileTile(
              'Identity verification',
              key: const ValueKey('settings-identity-verification'),
              icon: 'identity',
              subtitle: 'BVN and banking verification',
              onTap: () =>
                  profilePush<void>(context, AppRoutes.kycVerification),
            ),
          ],
        ),
        const ProfileCopy(
          'Changes to sensitive settings may require your transaction passcode.',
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
    key: ValueKey('preferences:$section'),
    title: switch (section) {
      'notifications' => 'Notifications',
      'appearance' => 'Appearance & display',
      _ => 'Language & region',
    },
    load: (r) async {
      final p = await r.get('/profile/preferences');
      await profilePreferencesUpdate(p);
      if (section == 'notifications') {
        p['email'] = (await r.get('/profile'))['email'];
      }
      return p;
    },
    builder: (context, p, r, refresh) {
      Future<void> save(String key, dynamic value) =>
          AppProcessing.instance.run(() async {
            try {
              await r.patch('/profile/preferences', {key: value});
              await profilePreferencesUpdate({key: value});
              if (context.mounted && key == 'theme') {
                context.read<ThemeCubit>().setMode(value as String);
              }
              await refresh();
            } catch (e) {
              if (context.mounted) profileMessage(context, profileError(e));
            }
          });

      Widget toggle(
        String title,
        String key, {
        String? description,
        IconData? icon,
      }) => ProfileTile(
        title,
        iconData: icon,
        subtitle: description,
        trailing: ProfileSwitch(
          value: p[key] == true,
          onChanged: (value) => save(key, value),
        ),
      );
      return switch (section) {
        'notifications' => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const ProfileCopy(
              'Stay informed about your wallet without the noise. Preferences save automatically.',
            ),
            ProfileGroup(
              title: 'Delivery channels',
              children: [
                ValueListenableBuilder<Map<String, dynamic>>(
                  valueListenable: ProfilePreferences.instance,
                  builder: (context, local, _) => ProfileTile(
                    'Push notifications',
                    subtitle: 'On this device',
                    trailing: ProfileSwitch(
                      value: local['pushEnabled'] != false,
                      onChanged: (value) =>
                          AppProcessing.instance.run(() async {
                            try {
                              if (value) {
                                await getIt<PushSessionSync>().start();
                              } else {
                                await getIt<PushSessionSync>().stop();
                              }
                              await profileLocal('pushEnabled', value);
                            } catch (e) {
                              if (context.mounted) {
                                profileMessage(context, profileError(e));
                              }
                            }
                          }),
                    ),
                  ),
                ),
                toggle(
                  'Email notifications',
                  'emailNotifications',
                  description: p['email'] as String? ?? 'Your account email',
                ),
              ],
            ),
            ProfileGroup(
              title: 'Wallet activity',
              children: [
                toggle(
                  'Approval alerts',
                  'approvalAlerts',
                  description: 'When your AI agent needs permission',
                ),
                toggle(
                  'Transaction updates',
                  'transactionUpdates',
                  description: 'Completed, pending and failed payments',
                ),
                toggle(
                  'Spending alerts',
                  'spendingAlerts',
                  description: 'Approaching your spending limit',
                ),
                toggle(
                  'Renewal reminders',
                  'renewalReminders',
                  description: 'Upcoming subscriptions and price changes',
                ),
              ],
            ),
            const ProfileNotice(
              'Critical account and security messages remain enabled. Channel preferences don’t turn these off.',
              title: 'Security alerts · Always on',
              icon: 'security',
            ),
            ProfileGroup(
              title: 'Optional updates',
              children: [
                toggle(
                  'Product news & offers',
                  'productNews',
                  description: 'Optional marketing from Bonde',
                ),
              ],
            ),
            const ProfileCopy(
              'Push delivery also depends on your device’s notification permissions.',
            ),
          ],
        ),
        'appearance' => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const ProfileCopy(
              'Choose a comfortable view for your wallet. Changes save automatically.',
            ),
            ProfileGroup(
              title: 'Theme',
              children: [
                for (final e in {
                  'system': 'System',
                  'light': 'Light',
                  'dark': 'Dark',
                }.entries)
                  ProfileTile(
                    e.value,
                    subtitle: e.key == 'system'
                        ? 'Match your device’s appearance'
                        : null,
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
              title: 'Wallet display',
              children: [
                toggle(
                  'Hide balances by default',
                  'hideBalances',
                  description: 'Reveal amounts only when you choose',
                  icon: Icons.visibility_off_outlined,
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
    footer: (context, p, r, refresh) => ProfileButton.primary(
      borderRadius: 28,
      isLoading: busy,
      onPressed: () async {
        setState(() => busy = true);
        try {
          await r.patch('/profile/preferences', draft!);
          await profilePreferencesUpdate(draft!);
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
    builder: (context, p, r, refresh) {
      draft ??= {
        'language': p['language'] ?? 'en',
        'region': p['region'] ?? 'NG',
        'dateFormat': p['dateFormat'] ?? 'd MMM yyyy',
        'timeZone': p['timeZone'] ?? 'device',
      };
      Widget choice(String title, String key, Map<String, String> options) =>
          ProfileTile(
            title,
            icon: key == 'region' ? 'global_search' : null,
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
          const ProfileCopy(
            'Set how Bonde displays language, dates and currencies.',
          ),
          ProfileGroup(
            title: 'App language',
            children: [
              for (final entry in {
                'en': 'English',
                'device': 'Use device language',
              }.entries)
                ProfileTile(
                  entry.value,
                  subtitle: entry.key == 'en'
                      ? 'Use English throughout Bonde'
                      : null,
                  trailing: Icon(
                    draft!['language'] == entry.key
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: draft!['language'] == entry.key
                        ? Colors.deepOrange
                        : null,
                  ),
                  onTap: () => setState(() => draft!['language'] = entry.key),
                ),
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
                'device': 'Device time zone',
                'UTC': 'UTC',
                'Africa/Lagos': 'Africa/Lagos',
              }),
            ],
          ),
          const ProfileCopy(
            'Your account’s legal country is managed through identity verification and is separate from these preferences.',
          ),
        ],
      );
    },
  );
}

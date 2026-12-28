import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/di/di.dart';
import '../../../core/notifications/push_service.dart';
import '../../../core/notifications/push_session_sync.dart';
import '../../../core/router/app_routes.dart';
import '../../approvals/presentation/approval_action_owner.dart';
import '../data/profile_request_scope.dart';
import 'card_funding_limit_screen.dart';
import 'preference_editor_state.dart';
import 'profile_preferences.dart';
import 'profile_widgets.dart';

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
                onTap: () async {
                  await profilePush<void>(context, '/app/profile/${row.$3}');
                  if (context.mounted) await refresh();
                },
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

class PreferencesScreen extends StatefulWidget {
  const PreferencesScreen({super.key, required this.section});
  final String section;
  @override
  State<PreferencesScreen> createState() => _PreferencesScreenState();
}

class _PreferencesScreenState extends State<PreferencesScreen>
    with PreferenceEditorState<PreferencesScreen> {
  String get section => widget.section;
  bool? pushAllowed;
  bool pushReady = false;
  @override
  Widget build(BuildContext context) => ProfilePage(
    key: ValueKey('preferences:$section'),
    title: switch (section) {
      'notifications' => 'Notifications',
      'appearance' => 'Appearance & display',
      _ => 'Language & region',
    },
    load: (r) async {
      final p = await loadPreferences(r);
      if (section == 'notifications') {
        p['email'] = (await r.get('/profile'))['email'];
        pushAllowed = null; pushReady = false;
        try {
          if (getIt.isRegistered<PushService>()) pushAllowed = await getIt<PushService>().checkPermission();
          r.checkOwner();
          if (getIt.isRegistered<PushSessionSync>()) pushReady = getIt<PushSessionSync>().registered;
        } on ProfileRequestRetired { rethrow; } catch (_) { /* Explicit enable can retry without assuming delivery. */ }

      }
      return p;
    },
    builder: (context, source, r, refresh) {
      final p = values(source);
      Future<void> save(String key, dynamic value) =>
          savePreferences(r, p, {key: value});
      Widget toggle(
        String title,
        String key, {
        String? description,
        IconData? icon,
      }) => MergeSemantics(
        child: ProfileTile(
          title,
          iconData: icon,
          subtitle: description,
          trailing: ProfileSwitch(
            value: p[key] == true,
            onChanged: editable ? (value) => save(key, value) : null,
          ),
        ),
      );
      return switch (section) {
        'notifications' => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            feedback(r),
            const ProfileCopy(
              'Stay informed about your wallet without the noise. Preferences save automatically.',
            ),
            ProfileGroup(
              title: 'Delivery channels',
              children: [
                MergeSemantics(
                  child: ValueListenableBuilder<Map<String, dynamic>>(
                    valueListenable: ProfilePreferences.instance,
                    builder: (context, local, _) => ProfileTile(
                      'Push notifications',
                      subtitle: 'On this device',
                      trailing: ProfileSwitch(
                        value: local['pushEnabled'] != false && pushAllowed == true && pushReady,
                        onChanged: !editable
                            ? null
                            : (value) async {
                                setState(() {
                                  busy = true;
                                  error = notice = null;
                                });
                                try {
                                  final sync = getIt<PushSessionSync>();
                                  if (value) {
                                    final allowed = await getIt<PushService>()
                                        .checkPermission();
                                    ProfileRequestScope.current?.check();
                                    if (!allowed) {
                                      if (mounted) {
                                        setState(
                                          () => error =
                                              'Notifications are blocked or not allowed yet. Enable Bonde notifications in device settings, then try again.',
                                        );
                                      }
                                      return;
                                    }
                                    await sync.start();
                                    ProfileRequestScope.current?.check();
                                    if (!sync.registered) {
                                      if (mounted) {
                                        setState(
                                          () => error =
                                              'Push registration could not be confirmed. Try again when connected.',
                                        );
                                      }
                                      return;
                                    }
                                  } else {
                                    await sync.stop();
                                    ProfileRequestScope.current?.check();
                                  }
                                  await profileLocal('pushEnabled', value);
                                pushAllowed = value ? true : pushAllowed;
                                pushReady = value && sync.registered;
                                  if (mounted) {
                                    setState(
                                      () => notice =
                                          !value && sync.removalUnconfirmed
                                          ? 'Push is off in this app. Server removal could not be confirmed; device notifications may continue until you disable them in device settings.'
                                          : 'Device push preference saved.',
                                    );
                                  }
                                } on ProfileRequestRetired {
                                  // A replaced or covered session cannot save this preference.
                                } catch (_) {
                                  if (mounted) {
                                    setState(
                                      () => error =
                                          'Unable to update device push. Check device permissions and your connection, then try again.',
                                    );
                                  }
                                } finally {
                                  if (mounted) {
                                    setState(() => busy = false);
                                    revealFeedback();
                                  }
                                }
                              },
                      ),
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
            ProfileCopy(pushAllowed == false
                ? 'Device notifications are blocked or not allowed yet. Enable Bonde notifications in device settings, then switch push on here.'
                : pushAllowed == null
                ? 'Device permission could not be checked. Switch push on to check again; no permission prompt opens automatically.'
                : !pushReady
                ? 'Push registration is not confirmed on this device. Switch push on to retry when connected.'
                : 'Push registration is confirmed on this device. Delivery also depends on device settings.'),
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
            feedback(r),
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
                  _PreferenceRadio(
                    e.value,
                    selected: p['theme'] == e.key,
                    subtitle: e.key == 'system'
                        ? 'Match your device’s appearance'
                        : null,
                    onTap: editable && p['theme'] != e.key
                        ? () => save('theme', e.key)
                        : null,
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

class _LanguageRegionScreenState extends State<LanguageRegionScreen>
    with PreferenceEditorState<LanguageRegionScreen> {
  Map<String, dynamic>? draft;

  @override
  Widget build(BuildContext context) => ProfilePage(
    title: 'Language & region',
    load: loadPreferences,
    footer: (context, p, r, refresh) => ProfileButton.primary(
      borderRadius: 28,
      showProcessing: false,
      isLoading: busy,
      onPressed: !editable || draft == null || draft!.isEmpty
          ? null
          : () => savePreferences(
              r,
              values(p),
              Map.from(draft!),
              onConfirmed: () => draft = {},
            ),
      label: busy ? 'Saving preferences…' : 'Save preferences',
    ),
    builder: (context, p, r, refresh) {
      draft ??= {};
      final current = {...values(p), ...draft!};
      void choose(String key, String value) {
        if (!editable) return;
        setState(() {
          if (value == values(p)[key]) {
            draft!.remove(key);
          } else {
            draft![key] = value;
          }
          notice = error = null;
        });
      }

      Widget choice(String title, String key, Map<String, String> options) =>
          ProfileTile(
            title,
            icon: key == 'region' ? 'global_search' : null,
            value: options['${current[key]}'] ?? '${current[key]}',
            onTap: !editable
                ? null
                : () async {
                    final owner = profileAction;
                    if (owner == null) return;
                    final value = await profileSheet<String>(
                      context,
                      _PreferenceChoices(
                        title: title,
                        selected: '${current[key]}',
                        options: options,
                        owner: owner,
                      ),
                    );
                    if (mounted && owner.active && value != null) {
                      choose(key, value);
                    }
                  },
          );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          feedback(r, onConfirmed: () => draft = {}),
          const ProfileCopy(
            'Choose your regional display preferences. Bonde currently displays English and wallet amounts remain in NGN.',
          ),
          ProfileGroup(
            title: 'App language',
            children: [
              for (final entry in {
                'en': 'English',
                'device': 'Use device language',
              }.entries)
                _PreferenceRadio(
                  entry.value,
                  selected: current['language'] == entry.key,
                  subtitle: entry.key == 'en'
                      ? 'Use English throughout Bonde'
                      : 'English is used when your device language is not supported',
                  onTap: !editable ? null : () => choose('language', entry.key),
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
                'Europe/London': 'Europe/London',
                'America/New_York': 'America/New_York',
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

class _PreferenceRadio extends StatelessWidget {
  const _PreferenceRadio(
    this.title, {
    required this.selected,
    this.subtitle,
    this.onTap,
  });
  final String title;
  final String? subtitle;
  final bool selected;
  final FutureOr<void> Function()? onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    checked: selected,
    inMutuallyExclusiveGroup: true,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: ProfileTile(
        title,
        subtitle: subtitle,
        trailing: ExcludeSemantics(
          child: Icon(
            selected ? Icons.radio_button_checked : Icons.radio_button_off,
            color: selected ? Colors.deepOrange : null,
            size: context.dsR(22),
          ),
        ),
        onTap: onTap,
      ),
    ),
  );
}

class _PreferenceChoices extends StatelessWidget {
  const _PreferenceChoices({
    required this.title,
    required this.selected,
    required this.options,
    required this.owner,
  });
  final String title, selected;
  final Map<String, String> options;
  final ApprovalActionOwner owner;
  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: owner.session?.stream,
    builder: (context, _) => !owner.owned
        ? Column(
            children: [
              const ProfileNotice(
                'Your session changed. Close this list and reopen Profile.',
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
            ],
          )
        : Column(
            children: [
              ProfileCopy(title, heading: true),
              for (final e in options.entries)
                _PreferenceRadio(
                  e.value,
                  selected: selected == e.key,
                  onTap: () async {
                    if (owner.owned) Navigator.of(context).pop(e.key);
                  },
                ),
            ],
          ),
  );
}

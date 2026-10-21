import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'profile_widgets.dart';

const _faq = <(String, String, String)>[
  (
    'Wallet & transactions',
    'How do I add money to my wallet?',
    'Open Wallet and choose Deposit. Use the bank account details provided for your deposit. Your balance updates after the payment is confirmed.',
  ),
  (
    'Cards & approvals',
    'Why does a transaction need approval?',
    'Some card rules require you to approve a payment. Open Approvals to review the amount and merchant before deciding.',
  ),
  (
    'Plans & subscriptions',
    'What happens when I cancel Premium?',
    'Your current benefits stay active until the end of the paid period. Existing cards remain available; Free-plan limits apply to new cards.',
  ),
  (
    'Account & security',
    'How do I keep my account secure?',
    'Use a strong password and transaction passcode, review your devices and sessions, and never share a password, PIN or verification code.',
  ),
];

class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});
  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  String search = '';
  @override
  Widget build(BuildContext context) => ProfilePage(
    title: 'Help & support',
    load: (r) async => {'tickets': await r.list('/profile/support')},
    builder: (context, p, r, refresh) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ProfileCopy('How can we help?', heading: true),
        TextField(
          onChanged: (v) => setState(() => search = v),
          decoration: const InputDecoration(
            hintText: 'Search for help',
            prefixIcon: Icon(Icons.search),
          ),
        ),
        SizedBox(height: context.dsH(24)),
        ProfileGroup(
          title: 'Browse topics',
          children: [
            for (final topic in _faq)
              ProfileTile(
                topic.$1,
                icon: switch (topic.$1) {
                  'Wallet & transactions' => 'card',
                  'Cards & approvals' => 'security',
                  'Plans & subscriptions' => 'renew',
                  _ => 'person',
                },
                onTap: () => profileSheet<void>(
                  context,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ProfileCopy(topic.$2, heading: true),
                      ProfileCopy(topic.$3),
                    ],
                  ),
                ),
              ),
          ],
        ),
        ProfileGroup(
          title: 'Popular questions',
          children: [
            for (final topic in _faq.where(
              (f) => '${f.$1} ${f.$2} ${f.$3}'.toLowerCase().contains(
                search.toLowerCase(),
              ),
            ))
              ProfileTile(
                topic.$2,
                onTap: () => profileSheet<void>(
                  context,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ProfileCopy(topic.$2, heading: true),
                      ProfileCopy(topic.$3),
                    ],
                  ),
                ),
              ),
          ],
        ),
        BondeButton.primary(
          borderRadius: 28,
          onPressed: () async {
            await profileSheet<bool>(
              context,
              _SupportForm(
                submit: (subject, message) async {
                  await r.post('/profile/support', {
                    'subject': subject,
                    'message': message,
                  });
                },
              ),
            );
            await refresh();
          },
          label: 'Contact support',
        ),
        SizedBox(height: context.dsH(12)),
        const ProfileCopy(
          'We’ll never ask for your password, passcode or card security code.',
        ),
        if (((p['tickets'] as List).cast<Map<String, dynamic>>()).isNotEmpty)
          ProfileGroup(
            title: 'Your requests',
            children: [
              for (final t
                  in (p['tickets'] as List).cast<Map<String, dynamic>>())
                ProfileTile(
                  '${t['subject']}',
                  value: '${t['status']}',
                  onTap: () => context.push('/app/profile/support/${t['id']}'),
                ),
            ],
          ),
      ],
    ),
  );
}

class _SupportForm extends StatefulWidget {
  const _SupportForm({required this.submit});
  final Future<void> Function(String, String) submit;
  @override
  State<_SupportForm> createState() => _SupportFormState();
}

class _SupportFormState extends State<_SupportForm> {
  final subject = TextEditingController(), message = TextEditingController();
  bool busy = false;
  @override
  void dispose() {
    subject.dispose();
    message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const ProfileCopy('Contact support', heading: true),
      BondeTextField(controller: subject, label: 'Subject'),
      SizedBox(height: context.dsH(16)),
      BondeTextField(
        controller: message,
        label: 'How can we help?',
        maxLines: 6,
      ),
      SizedBox(height: context.dsH(20)),
      BondeButton.primary(
        borderRadius: 28,
        isLoading: busy,
        onPressed: () async {
          if (subject.text.trim().length < 3 ||
              message.text.trim().length < 5) {
            profileMessage(
              context,
              'Enter a subject and describe what happened.',
            );
            return;
          }
          setState(() => busy = true);
          try {
            await widget.submit(subject.text.trim(), message.text.trim());
            if (context.mounted) {
              Navigator.pop(context, true);
              profileMessage(context, 'Support request sent.');
            }
          } catch (e) {
            if (context.mounted) profileMessage(context, profileError(e));
          } finally {
            if (mounted) setState(() => busy = false);
          }
        },
        label: 'Send request',
      ),
    ],
  );
}

class SupportTicketScreen extends StatelessWidget {
  const SupportTicketScreen({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) => ProfilePage(
    title: 'Support request',
    load: (r) => r.get('/profile/support/$id'),
    builder: (context, p, r, refresh) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProfileCopy('${p['subject']}', heading: true),
        ProfileCopy('Status: ${p['status']}'),
        for (final m in (p['messages'] as List).cast<Map<String, dynamic>>())
          ProfileGroup(
            title: m['role'] == 'SUPPORT' ? 'Bonde support' : 'You',
            children: [
              ProfileTile('${m['body']}', subtitle: '${m['createdAt']}'),
            ],
          ),
      ],
    ),
  );
}

Future<void> openProfileLegal(BuildContext context, String? url) async {
  final uri = Uri.tryParse(url ?? 'https://www.usebonde.com');
  try {
    if (uri == null ||
        uri.scheme != 'https' ||
        !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw const FormatException('Unable to open this link.');
    }
  } catch (e) {
    if (context.mounted) profileMessage(context, profileError(e));
  }
}

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});
  @override
  Widget build(BuildContext context) => ProfilePage(
    title: 'About Bonde',
    load: (r) async => {
      'catalog': await r.get('/billing/catalog'),
      'version': await PackageInfo.fromPlatform(),
    },
    builder: (context, p, r, refresh) {
      final info = p['version'] as PackageInfo;
      final legal =
          (p['catalog'] as Map<String, dynamic>)['legal']
              as Map<String, dynamic>;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: context.dsH(20)),
          Center(
            child: Image.asset(
              'assets/logo/logo.png',
              width: context.dsW(140),
              height: context.dsH(70),
              fit: BoxFit.contain,
            ),
          ),
          const Center(child: ProfileCopy('Your AI-powered wallet')),
          Center(
            child: ProfileCopy('Version ${info.version} (${info.buildNumber})'),
          ),
          const ProfileCopy(
            'Bonde helps you manage your wallet, cards and everyday spending, with controls that keep you in charge.',
          ),
          ProfileGroup(
            children: [
              ProfileTile(
                'What’s new',
                icon: 'whats_new',
                onTap: () => profileSheet<void>(
                  context,
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ProfileCopy('What’s new', heading: true),
                      ProfileCopy(
                        'Manage your profile, security settings, devices, plan and AI credits in one place.',
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          ProfileGroup(
            title: 'Legal',
            children: [
              for (final row in [
                ('Terms of service', 'terms'),
                ('Privacy policy', 'privacy'),
                ('Subscription terms', 'subscription'),
              ])
                ProfileTile(
                  row.$1,
                  icon: 'file',
                  onTap: () =>
                      openProfileLegal(context, legal[row.$2] as String?),
                ),
              ProfileTile(
                'Open-source licenses',
                icon: 'code',
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: 'Bonde',
                  applicationVersion: info.version,
                ),
              ),
            ],
          ),
          const Center(
            child: ProfileCopy('Made for a smarter financial life.'),
          ),
        ],
      );
    },
  );
}

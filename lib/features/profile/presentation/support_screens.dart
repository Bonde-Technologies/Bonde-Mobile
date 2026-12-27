import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vector_graphics/vector_graphics.dart';
import '../data/profile_request_scope.dart';
import 'profile_widgets.dart';
import 'support_widgets.dart';

const _faq = <(String, String, String)>[
  (
    'Wallet & transactions',
    'Why is my payment pending?',
    'A pending payment is awaiting confirmation. Open the transaction to check its status. Your balance updates once the payment is confirmed; avoid repeating the same payment while it is pending.',
  ),
  (
    'Cards & approvals',
    'How do AI approvals work?',
    'Some card rules require you to approve a payment. Open Approvals to review the amount and merchant before deciding.',
  ),
  (
    'Plans & subscriptions',
    'How do I cancel a Bonde plan?',
    'Open Profile, then Subscription & billing and Cancel subscription. Your current benefits stay active until the end of the paid period. Existing cards remain available; Free-plan limits apply to new cards.',
  ),
  (
    'Account & security',
    'How do I change my passcode?',
    'Open Settings, then Security and Transaction passcode. Enter your current 4-digit passcode, choose a new passcode and confirm it. Never share your passcode or verification codes.',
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
    load: (r) async {
      try {
        return {'tickets': await r.list('/profile/support')};
      } on ProfileRequestRetired {
        rethrow;
      } catch (error) {
        return {
          'tickets': <Map<String, dynamic>>[],
          'ticketError': profileError(error),
        };
      }
    },
    builder: (context, p, r, refresh) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ProfileCopy('How can we help?', heading: true),
        const ProfileCopy('Search help'),
        TextField(
          onChanged: (v) => setState(() => search = v),
          decoration: const InputDecoration(
            hintText: 'Search questions or topics',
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
                iconData: topic.$1 == 'Wallet & transactions'
                    ? Icons.account_balance_wallet_outlined
                    : null,
                icon: switch (topic.$1) {
                  'Wallet & transactions' => 'card',
                  'Cards & approvals' => 'card',
                  'Plans & subscriptions' => 'renew',
                  _ => 'security',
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
            for (final topic in [_faq[0], _faq[1], _faq[3], _faq[2]].where(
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
        ProfileGroup(
          children: [
            const ProfileTile(
              'Need a hand?',
              subtitle:
                  'Send a message to the Bonde support team from the app.',
            ),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: context.dsW(16),
                vertical: context.dsH(12),
              ),
              child: ProfileButton.primary(
                borderRadius: 28,
                onPressed: () => _contactSupport(
                  context,
                  (subject, message) => r.post('/profile/support', {
                    'subject': subject,
                    'message': message,
                  }),
                  refresh,
                ),
                label: 'Contact support',
              ),
            ),
          ],
        ),
        SizedBox(height: context.dsH(12)),
        const ProfileCopy(
          'Never share your password, passcode or verification codes with anyone, including support.',
        ),
        if (p['ticketError'] != null)
          ProfileGroup(
            title: 'Your requests',
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const ProfileCopy(
                      'Could not load your requests',
                      heading: true,
                    ),
                    ProfileCopy('${p['ticketError']}'),
                    ProfileButton.outlined(
                      onPressed: refresh,
                      label: 'Try again',
                    ),
                  ],
                ),
              ),
            ],
          )
        else if ((p['tickets'] as List).isEmpty)
          const ProfileGroup(
            title: 'Your requests',
            children: [
              Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'No support requests yet.',
                  style: TextStyle(fontSize: 14, height: 1.5),
                ),
              ),
            ],
          )
        else
          ProfileGroup(
            title: 'Your requests',
            children: [
              for (final ticket
                  in (p['tickets'] as List).cast<Map<String, dynamic>>())
                ProfileTile(
                  '${ticket['subject']}',
                  value: supportStatus(ticket['status']),
                  subtitle: supportDate(ticket['updatedAt']),
                  onTap: () => profilePush<void>(
                    context,
                    '/app/profile/support/${Uri.encodeComponent('${ticket['id']}')}',
                  ),
                ),
            ],
          ),
      ],
    ),
  );
}

class _SupportSubmission {
  const _SupportSubmission(this.id);
  final String? id;
}

Future<void> _contactSupport(
  BuildContext context,
  Future<Map<String, dynamic>> Function(String, String) submit,
  Future<void> Function() refresh,
) async {
  final owner = profileAction;
  final result = await profileSheet<_SupportSubmission>(
    context,
    _SupportForm(submit: submit, owned: () => owner?.owned ?? false),
  );
  if (!context.mounted || result == null || profileAction?.active == false) {
    return;
  }
  profileMessage(
    context,
    result.id == null
        ? 'Support request sent. Refresh your requests to find it.'
        : 'Support request sent.',
  );
  if (result.id != null) {
    await profilePush<void>(
      context,
      '/app/profile/support/${Uri.encodeComponent(result.id!)}',
    );
  }
  await refresh();
}

class _SupportForm extends StatefulWidget {
  const _SupportForm({required this.submit, required this.owned});
  final Future<Map<String, dynamic>> Function(String, String) submit;
  final bool Function() owned;
  @override
  State<_SupportForm> createState() => _SupportFormState();
}

class _SupportFormState extends State<_SupportForm> {
  final subject = TextEditingController(), message = TextEditingController();
  bool busy = false;
  String? error;

  void _clearError(String _) {
    if (error != null) setState(() => error = null);
  }

  @override
  void dispose() {
    subject.dispose();
    message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<dynamic>(
    stream: profileSession(context)?.stream,
    builder: (context, _) => widget.owned()
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const ProfileCopy('Contact support', heading: true),
              BondeTextField(
                controller: subject,
                label: 'Subject',
                onChanged: _clearError,
                enabled: !busy,
              ),
              SizedBox(height: context.dsH(16)),
              BondeTextField(
                controller: message,
                label: 'How can we help?',
                onChanged: _clearError,
                maxLines: 6,
                enabled: !busy,
              ),
              const SizedBox(height: 8),
              const ProfileCopy(
                'Subject: 3–255 characters. Message: 5–4,000 characters.',
              ),
              SizedBox(height: context.dsH(20)),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                ),
              ProfileButton.primary(
                borderRadius: 28,
                isLoading: busy,
                onPressed: () async {
                  if (busy) return;
                  final title = subject.text.trim(), body = message.text.trim();
                  if (title.runes.length < 3 || body.runes.length < 5) {
                    setState(
                      () =>
                          error = 'Enter a subject and describe what happened.',
                    );
                    return;
                  }
                  if (title.runes.length > 255 || body.runes.length > 4000) {
                    setState(
                      () => error =
                          'Use a subject of up to 255 characters and a message of up to 4,000 characters.',
                    );
                    return;
                  }
                  setState(() {
                    error = null;
                    busy = true;
                  });
                  try {
                    final record = await widget.submit(title, body);
                    if (!context.mounted || profileAction?.active == false) {
                      return;
                    }
                    final value = record['id'];
                    final id =
                        value is String &&
                            RegExp(
                              r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
                            ).hasMatch(value)
                        ? value
                        : null;
                    Navigator.pop(context, _SupportSubmission(id));
                  } catch (e) {
                    if (mounted) setState(() => error = profileError(e));
                  } finally {
                    if (mounted) setState(() => busy = false);
                  }
                },
                label: 'Send request',
              ),
            ],
          )
        : const ProfileNotice(
            'Your session changed. Close this form and reopen support to continue.',
          ),
  );
}

class SupportTicketScreen extends StatelessWidget {
  const SupportTicketScreen({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) => ProfilePage(
    key: ValueKey('support:$id'),
    title: 'Support request',
    load: (r) async {
      final ticket = await r.get('/profile/support/$id');
      if (ticket['id'] != id) {
        throw const FormatException(
          'This support request could not be verified. Reopen support.',
        );
      }
      return ticket;
    },
    backFallback: '/app/profile/support',
    builder: (context, p, r, refresh) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SupportTicketSummary(ticket: p),
        SupportConversation(
          messages: (p['messages'] as List).cast<Map<String, dynamic>>(),
        ),
        if (p['status'] == 'OPEN' || p['status'] == 'PENDING')
          _SupportReply(
            key: ValueKey('reply:$id'),
            submit: (message) async {
              final ticket = await r.post('/profile/support/$id/messages', {
                'message': message,
              });
              if (ticket['id'] != id) {
                throw const FormatException(
                  'The reply could not be verified. Refresh this request before trying again.',
                );
              }
            },
            refresh: refresh,
          )
        else if (p['status'] == 'RESOLVED') ...[
          const ProfileNotice(
            'This request is resolved. Create a new request if you need more help.',
          ),
          ProfileButton.primary(
            onPressed: () => _contactSupport(
              context,
              (subject, message) => r.post('/profile/support', {
                'subject': subject,
                'message': message,
              }),
              refresh,
            ),
            label: 'Contact support',
            borderRadius: 28,
          ),
        ] else
          const ProfileNotice(
            'The request status is unavailable. Refresh before replying.',
          ),
        const SizedBox(height: 12),
        ProfileButton.outlined(onPressed: refresh, label: 'Refresh request'),
      ],
    ),
  );
}

class _SupportReply extends StatefulWidget {
  const _SupportReply({super.key, required this.submit, required this.refresh});
  final Future<void> Function(String) submit;
  final Future<void> Function() refresh;
  @override
  State<_SupportReply> createState() => _SupportReplyState();
}

class _SupportReplyState extends State<_SupportReply> {
  final controller = TextEditingController();
  bool busy = false;
  String? error, notice;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      BondeTextField(
        controller: controller,
        label: 'Reply to support',
        maxLines: 4,
        enabled: !busy,
        onChanged: (_) {
          if (error != null || notice != null) {
            setState(() {
              error = null;
              notice = null;
            });
          }
        },
      ),
      const SizedBox(height: 8),
      const ProfileCopy('Up to 4,000 characters.'),
      if (error != null)
        Semantics(liveRegion: true, child: ProfileNotice(error!)),
      if (notice != null)
        Semantics(liveRegion: true, child: ProfileNotice(notice!)),
      SizedBox(height: context.dsH(16)),
      ProfileButton.primary(
        label: 'Send reply',
        isLoading: busy,
        onPressed: () async {
          if (busy) return;
          final message = controller.text.trim();
          if (message.isEmpty || message.runes.length > 4000) {
            setState(() => error = 'Enter a reply of up to 4,000 characters.');
            return;
          }
          setState(() {
            busy = true;
            error = null;
            notice = null;
          });
          try {
            await widget.submit(message);
            if (!mounted || profileAction?.active == false) return;
            controller.clear();
            setState(() => notice = 'Reply sent.');
            await widget.refresh();
          } catch (e) {
            if (mounted) setState(() => error = profileError(e));
          } finally {
            if (mounted) setState(() => busy = false);
          }
        },
      ),
    ],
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
          const SizedBox(height: 32),
          const Center(
            child: VectorGraphic(
              loader: AssetBytesLoader('assets/logo/about-wordmark.svg.vec'),
              semanticsLabel: 'Bonde',
              width: 130,
              height: 40.42,
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              'Your AI-powered wallet',
              style: TextStyle(
                fontSize: context.dsSp(14),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Center(child: ProfileCopy('Version ${info.version}')),
          const SizedBox(height: 32),
          const ProfileCopy(
            'Bonde brings your wallet, virtual cards and AI assistance together. Manage spending, review approvals and keep track of subscriptions in one place.',
          ),
          ProfileGroup(
            title: 'Information',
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
                ('Terms & Conditions', 'terms', 'file'),
                ('Privacy policy', 'privacy', 'security'),
                ('Subscription terms', 'subscription', 'renew'),
              ])
                ProfileTile(
                  row.$1,
                  icon: row.$3,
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
            child: ProfileCopy(
              'Bonde helps you take action. You stay in control of approvals and wallet decisions.',
            ),
          ),
        ],
      );
    },
  );
}

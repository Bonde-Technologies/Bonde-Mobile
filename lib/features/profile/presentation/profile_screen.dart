import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/di/di.dart';
import '../../../core/notifications/push_session_sync.dart';
import '../../../core/router/app_routes.dart';
import '../../auth/presentation/session_cubit.dart';
import 'profile_widgets.dart';
import 'security_screens.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, this.edit = false});
  final bool edit;
  @override
  Widget build(BuildContext context) => ProfilePage(
    title: edit ? 'Edit profile' : 'Profile',
    load: (r) => r.get('/profile'),
    builder: (context, p, r, refresh) {
      Future<void> open(String page) async {
        await context.push('${AppRoutes.profile}/$page');
        if (context.mounted) await refresh();
      }

      Future<void> verifyIdentity() async {
        await context.push(AppRoutes.kycVerification);
        if (context.mounted) await refresh();
      }

      Future<bool> change(String key, String label) async {
        final saved = await profileSheet<bool>(
          context,
          _EditProfileField(
            label: label,
            value: '${p[key] ?? ''}',
            save: (value) async {
              await r.patch('/profile', {key: value});
            },
          ),
        );
        if (saved == true) {
          await refresh();
          if (context.mounted) {
            await context.read<SessionCubit>().refreshProfileNow();
          }
        }
        return saved == true;
      }

      final name = '${p['fullName'] ?? ''}'.trim();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (edit) ...[
            Center(
              child: Stack(
                children: [
                  CircleAvatar(
                    radius: context.dsR(36),
                    backgroundImage: p['avatarUrl'] is String
                        ? CachedNetworkImageProvider(p['avatarUrl'] as String)
                        : null,
                    child: p['avatarUrl'] == null
                        ? Text(
                            name.isEmpty ? '?' : name[0].toUpperCase(),
                            style: TextStyle(fontSize: context.dsSp(26)),
                          )
                        : null,
                  ),
                  if (edit)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: InkWell(
                        onTap: () async {
                          try {
                            final image = await ImagePicker().pickImage(
                              source: ImageSource.gallery,
                              maxWidth: 1200,
                              maxHeight: 1200,
                              imageQuality: 85,
                            );
                            if (image == null) return;
                            await r.avatar('${p['id']}', image);
                            await refresh();
                          } catch (e) {
                            if (context.mounted) {
                              profileMessage(context, profileError(e));
                            }
                          }
                        },
                        child: CircleAvatar(
                          radius: context.dsR(13),
                          child: Icon(Icons.edit, size: context.dsR(14)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(height: context.dsH(24)),
          ] else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(context.dsR(20)),
                  child: SizedBox(
                    width: context.dsR(64),
                    height: context.dsR(64),
                    child: p['avatarUrl'] is String
                        ? CachedNetworkImage(
                            imageUrl: p['avatarUrl'] as String,
                            fit: BoxFit.cover,
                            errorWidget: (_, _, _) =>
                                const Icon(Icons.person_outline),
                          )
                        : ColoredBox(
                            color: Theme.of(
                              context,
                            ).colorScheme.surfaceContainer,
                            child: Center(
                              child: Text(
                                name.isEmpty ? '?' : name[0].toUpperCase(),
                                style: TextStyle(fontSize: context.dsSp(28)),
                              ),
                            ),
                          ),
                  ),
                ),
                SizedBox(width: context.dsW(16)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name.isEmpty ? 'Your profile' : name.split(' ').first,
                        style: TextStyle(
                          fontSize: context.dsSp(24),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: context.dsH(4)),
                      Text(
                        name,
                        style: TextStyle(
                          fontSize: context.dsSp(14),
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      SizedBox(height: context.dsH(4)),
                      Text(
                        '${p['email'] ?? ''}',
                        style: TextStyle(
                          fontSize: context.dsSp(12),
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: context.dsH(24)),
          ],
          if (edit) ...[
            ProfileGroup(
              children: [
                ProfileTile(
                  'Full name',
                  icon: 'person',
                  value: name,
                  onTap: () => change('fullName', 'Full name'),
                ),
                ProfileTile(
                  'Email address',
                  icon: 'email',
                  value: '${p['email'] ?? ''}',
                  onTap: () => open('email'),
                ),
                ProfileTile(
                  'Phone number',
                  icon: 'phone',
                  value: '${p['phone'] ?? 'Add number'}',
                  onTap: () async {
                    final changed = await change('phone', 'Phone number');
                    if (changed &&
                        context.mounted &&
                        p['phoneVerified'] != true) {
                      await context.push(AppRoutes.phoneVerification);
                      if (context.mounted) await refresh();
                    }
                  },
                ),
                ProfileTile(
                  'Identity verification',
                  icon: 'identity',
                  value: p['identityVerified'] == true
                      ? 'Verified'
                      : 'Incomplete',
                  onTap: verifyIdentity,
                ),
              ],
            ),
            const ProfileCopy(
              'Your legal identity details are managed through identity verification.',
            ),
          ] else ...[
            if (p['identityVerified'] != true)
              GestureDetector(
                onTap: verifyIdentity,
                child: const ProfileNotice(
                  'Complete your verification\nIdentity verification is incomplete. Finish setup to unlock all wallet features.',
                ),
              ),
            ProfileGroup(
              title: 'Your account',
              children: [
                ProfileTile(
                  'Edit profile',
                  icon: 'person',
                  subtitle: 'Your name, photo and personal details',
                  onTap: () => open('edit'),
                ),
                ProfileTile(
                  'Your plan',
                  icon: 'renew',
                  subtitle: 'Explore your plan and Premium benefits',
                  onTap: () => open('plan'),
                ),
                ProfileTile(
                  'Subscription & billing',
                  icon: 'card',
                  onTap: () => open('billing'),
                ),
                ProfileTile(
                  'AI credits',
                  icon: 'security',
                  subtitle:
                      '100-credit one-time welcome grant · Manage credits',
                  onTap: () => open('credits'),
                ),
              ],
            ),
            ProfileGroup(
              title: 'Preferences & support',
              children: [
                ProfileTile(
                  'Settings',
                  icon: 'setting',
                  subtitle: 'Security, notifications and display',
                  onTap: () => context.push(AppRoutes.settings),
                ),
                ProfileTile(
                  'Help & support',
                  icon: 'support',
                  onTap: () => open('support'),
                ),
                ProfileTile('About', icon: 'info', onTap: () => open('about')),
              ],
            ),
            ProfileGroup(
              title: 'Account controls',
              children: [
                ProfileTile(
                  'Sign out',
                  icon: 'logout',
                  subtitle: 'Sign out on this device only',
                  onTap: () => _logout(context),
                ),
                ProfileTile(
                  'Delete account',
                  icon: 'delete',
                  subtitle: 'Withdraw funds and settle transactions first',
                  danger: true,
                  onTap: () async {
                    final confirmed = await profileSheet<bool>(
                      context,
                      const _AccountConfirmation(deletion: true),
                    );
                    if (confirmed != true || !context.mounted) return;
                    await profileSheet<void>(
                      context,
                      ProfilePasscode(
                        onSubmit: (pin) async {
                          final request = await r.post(
                            '/profile/deletion-request',
                            {'passcode': pin},
                          );
                          if (context.mounted) {
                            Navigator.pop(context);
                            profileMessage(
                              context,
                              'Deletion request ${request['id']} received. Our team will review it.',
                            );
                          }
                        },
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        ],
      );
    },
  );
  Future<void> _logout(BuildContext context) async {
    final confirmed = await profileSheet<bool>(
      context,
      const _AccountConfirmation(),
    );
    if (confirmed == true && context.mounted) {
      final session = context.read<SessionCubit>();
      try {
        await getIt<PushSessionSync>().stop();
      } catch (_) {
        /* Sign-out still proceeds if device unregister is unavailable. */
      }
      await session.logout();
    }
  }
}

class _AccountConfirmation extends StatelessWidget {
  const _AccountConfirmation({this.deletion = false});
  final bool deletion;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Center(
        child: Image.asset(
          'assets/icons/profile/${deletion ? 'account_deletion' : 'sign_out'}.png',
          width: BondeMetrics.sheetIconSize(context),
          height: BondeMetrics.sheetIconSize(context),
        ),
      ),
      SizedBox(height: context.dsH(20)),
      ProfileCopy(
        deletion ? 'Request account deletion?' : 'Sign out of Bonde?',
        heading: true,
      ),
      ProfileCopy(
        deletion
            ? 'Withdraw your wallet and card balances, resolve pending transactions and approvals, and cancel subscriptions before requesting deletion. We’ll confirm your identity and review your request. Records required by law will be retained.'
            : 'You can sign back in whenever you need your wallet.',
      ),
      BondeButton.primary(
        borderRadius: 28,
        onPressed: () => Navigator.pop(context, true),
        label: deletion ? 'Request deletion' : 'Sign out',
      ),
      BondeButton.text(
        onPressed: () => Navigator.pop(context, false),
        label: 'Cancel',
      ),
    ],
  );
}

class _EditProfileField extends StatefulWidget {
  const _EditProfileField({
    required this.label,
    required this.value,
    required this.save,
  });
  final String label, value;
  final Future<void> Function(String) save;
  @override
  State<_EditProfileField> createState() => _EditProfileFieldState();
}

class _EditProfileFieldState extends State<_EditProfileField> {
  late final controller = TextEditingController(text: widget.value);
  bool busy = false;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ProfileCopy('Edit ${widget.label.toLowerCase()}', heading: true),
      BondeTextField(controller: controller, label: widget.label),
      SizedBox(height: context.dsH(24)),
      BondeButton.primary(
        borderRadius: 28,
        isLoading: busy,
        onPressed: () async {
          if (controller.text.trim().isEmpty) {
            profileMessage(context, 'Enter ${widget.label.toLowerCase()}.');
            return;
          }
          setState(() => busy = true);
          try {
            await widget.save(controller.text.trim());
            if (context.mounted) Navigator.pop(context, true);
          } catch (e) {
            if (context.mounted) profileMessage(context, profileError(e));
          } finally {
            if (mounted) setState(() => busy = false);
          }
        },
        label: 'Save changes',
      ),
    ],
  );
}

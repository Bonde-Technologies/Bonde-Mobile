import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/notifications/push_session_sync.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/profile/data/profile_request_scope.dart';
import 'package:bonde/features/profile/presentation/billing_common.dart';
import 'profile_widgets.dart';
import 'package:bonde/features/profile/presentation/security_screens.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, this.edit = false});
  final bool edit;
  @override
  Widget build(BuildContext context) => ProfilePage(
    title: edit ? 'Personal Information' : 'Profile',
    load: (r) async {
      final results = await Future.wait([
        r.get('/profile'),
        r.get('/billing/summary').catchError((_) => <String, dynamic>{}),
      ]);
      return {...results[0], 'billing': results[1]};
    },
    builder: (context, p, r, refresh) {
      Future<void> open(String page) async {
        await profilePush<void>(context, '${AppRoutes.profile}/$page');
        if (context.mounted) await refresh();
      }

      Future<void> verifyIdentity() async {
        await profilePush<void>(context, AppRoutes.kycVerification);
        if (context.mounted) await refresh();
      }

      Future<bool> change(String key, String label) async {
        final saved = await profileSheet<bool>(
          context,
          _EditProfileField(
            label: label,
            value: '${p[key] ?? ''}',
            save: (value) async {
              await r.patch('/profile', {
                key: key == 'phone'
                    ? value.replaceAll(RegExp(r'[\s()-]'), '')
                    : value,
              });
            },
          ),
          title: label == 'Full name'
              ? 'Edit name'
              : 'Edit ${label.toLowerCase()}',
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
      final handle = '${p['username'] ?? p['handle'] ?? ''}'.trim();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (edit) ...[
            Center(
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(context.dsR(16)),
                    child: SizedBox.square(
                      dimension: context.dsR(72),
                      child: p['avatarUrl'] is String
                          ? CachedNetworkImage(
                              imageUrl: p['avatarUrl'] as String,
                              fit: BoxFit.cover,
                            )
                          : ColoredBox(
                              color: Theme.of(
                                context,
                              ).colorScheme.surfaceContainer,
                              child: Center(
                                child: Text(
                                  name.isEmpty ? '?' : name[0].toUpperCase(),
                                  style: TextStyle(fontSize: context.dsSp(26)),
                                ),
                              ),
                            ),
                    ),
                  ),
                  if (edit)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Tooltip(
                        message: 'Change profile photo',
                        child: InkWell(
                          onTap: () => runProfileAction(context, () async {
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
                          }),
                          child: CircleAvatar(
                            radius: context.dsR(13),
                            backgroundColor: const Color(0xFFFF4500),
                            foregroundColor: Colors.white,
                            child: Icon(
                              Icons.edit_outlined,
                              size: context.dsR(14),
                            ),
                          ),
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
                        handle.isNotEmpty
                            ? handle
                            : (name.isEmpty ? 'Your profile' : name),
                        style: TextStyle(
                          fontSize: context.dsSp(24),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: context.dsH(4)),
                      if (handle.isNotEmpty)
                        Text(
                          name,
                          style: TextStyle(
                            fontSize: context.dsSp(14),
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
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
              title: 'Personal information',
              dividers: true,
              children: [
                ProfileTile(
                  'Full name',
                  icon: 'person',
                  subtitle: name,
                  personalDetail: true,
                  trailing: Icon(
                    Icons.edit_outlined,
                    color: Colors.deepOrange,
                    size: context.dsR(18),
                  ),
                  onTap: () => change('fullName', 'Full name'),
                ),
                ProfileTile(
                  'Email address',
                  icon: 'email',
                  subtitle: '${p['email'] ?? ''}',
                  personalDetail: true,
                  trailing: Icon(
                    Icons.edit_outlined,
                    color: Colors.deepOrange,
                    size: context.dsR(18),
                  ),
                  onTap: () => open('email'),
                ),
                ProfileTile(
                  'Phone number',
                  icon: 'call',
                  subtitle: '${p['phone'] ?? 'Add number'}',
                  personalDetail: true,
                  trailing: Icon(
                    Icons.edit_outlined,
                    color: Colors.deepOrange,
                    size: context.dsR(18),
                  ),
                  onTap: () async {
                    final changed = await change('phone', 'Phone number');
                    if (!changed || !context.mounted) return;
                    final current = await r.get('/profile');
                    if (context.mounted && current['phoneVerified'] != true) {
                      await profilePush<void>(
                        context,
                        AppRoutes.phoneVerification,
                      );
                      if (context.mounted) await refresh();
                    }
                  },
                ),
                ProfileTile(
                  'Identity verification',
                  icon: 'identity',
                  subtitle: 'Banking identity · BVN verification',
                  value: p['identityVerified'] == true
                      ? 'Verified'
                      : 'Incomplete',
                  onTap: verifyIdentity,
                ),
              ],
            ),
            const ProfileCopy(
              'Legal identity details are managed through verification, not your display name.',
            ),
          ] else ...[
            if (p['identityVerified'] != true)
              GestureDetector(
                onTap: verifyIdentity,
                child: const ProfileNotice(
                  'Identity verification is incomplete. Finish setup to unlock all wallet features.',
                  title: 'Complete your verification',
                  icon: 'security_user',
                ),
              ),
            ProfileGroup(
              title: 'Your account',
              children: [
                ProfileTile(
                  'Edit profile',
                  iconData: Icons.edit_outlined,
                  subtitle: 'Your name, photo and personal details',
                  onTap: () => open('edit'),
                ),
                ProfileTile(
                  'Saved addresses',
                  iconData: Icons.place_outlined,
                  subtitle: 'Manage your delivery address',
                  onTap: () =>
                      profilePush<void>(context, AppRoutes.savedAddresses),
                ),
                ProfileTile(
                  'Your plan',
                  icon: 'renew',
                  subtitle: (p['billing'] as Map?)?['plan'] == 'PREMIUM'
                      ? 'Premium · Manage your plan'
                      : (p['billing'] as Map?)?['plan'] == 'FREE'
                      ? 'Free · Explore Premium'
                      : 'Explore Premium',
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
                  subtitle: '${welcomeCreditsDescription(p)} · Manage credits',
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
                  onTap: () => profilePush<void>(context, AppRoutes.settings),
                ),
                ProfileTile(
                  'Help & support',
                  icon: 'support',
                  onTap: () => open('support'),
                ),
                ProfileTile(
                  'About Bonde',
                  icon: 'info',
                  onTap: () => open('about'),
                ),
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
      ProfileRequestScope.current?.check();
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
      Text(
        deletion ? 'Request account deletion?' : 'Log out',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: context.dsSp(22),
          fontWeight: FontWeight.w600,
        ),
      ),
      SizedBox(height: context.dsH(12)),
      Text(
        deletion
            ? 'You’ll lose access to your Bonde wallet, virtual cards and AI history once deletion is complete.'
            : 'You’ll need to log in again to access your wallet and manage your card',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: context.dsSp(13),
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
      SizedBox(height: context.dsH(20)),
      if (deletion) ...[
        const ProfileGroup(
          children: [
            ProfileTile(
              'Before you request deletion',
              subtitle:
                  'Settle all pending transactions and withdraw any remaining funds. Cancel active subscriptions and resolve outstanding approvals first.',
            ),
          ],
        ),
        const ProfileCopy(
          'We’ll check your account and confirm your identity before processing the request. Some records may be retained as explained in the Privacy policy.',
        ),
      ],
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ProfileButton.primary(
            backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
            foregroundColor: Theme.of(context).colorScheme.onSurface,
            onPressed: () => Navigator.pop(context, false),
            label: 'Cancel',
          ),
          SizedBox(height: context.dsH(8)),
          ProfileButton.primary(
            onPressed: () => Navigator.pop(context, true),
            label: deletion ? 'Request deletion' : 'Log out',
          ),
        ],
      ),
      SizedBox(height: context.dsH(12)),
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
      Container(
        padding: EdgeInsets.all(context.dsW(12)),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(context.dsR(12)),
          border: Border.all(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
        child: Theme(
          data: Theme.of(context).copyWith(
            inputDecorationTheme: Theme.of(context).inputDecorationTheme
                .copyWith(
                  fillColor: const Color(0xFFFF4500).withValues(alpha: .05),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(context.dsR(8)),
                    borderSide: BorderSide(
                      color: const Color(0xFFFF4500).withValues(alpha: .45),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(context.dsR(8)),
                    borderSide: const BorderSide(color: Color(0xFFFF4500)),
                  ),
                ),
          ),
          child: BondeTextField(
            controller: controller,
            label: widget.label,
            enabled: !busy,
            keyboardType: widget.label == 'Phone number'
                ? TextInputType.phone
                : TextInputType.name,
          ),
        ),
      ),
      SizedBox(height: context.dsH(24)),
      ProfileButton.primary(
        borderRadius: 28,
        isLoading: busy,
        onPressed: busy
            ? null
            : () async {
                if (controller.text.trim().isEmpty) {
                  profileMessage(
                    context,
                    'Enter ${widget.label.toLowerCase()}.',
                  );
                  return;
                }
                if (widget.label == 'Phone number' &&
                    !RegExp(r'^\+?[0-9]{7,15}$').hasMatch(
                      controller.text.trim().replaceAll(RegExp(r'[\s()-]'), ''),
                    )) {
                  profileMessage(context, 'Enter a valid phone number.');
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

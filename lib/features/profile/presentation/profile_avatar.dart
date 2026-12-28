import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../data/profile_repository.dart';
import 'avatar_editor.dart';
import 'profile_media_lease.dart';
import 'profile_widgets.dart';

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.name,
    required this.url,
    required this.size,
    this.radius = 16,
  });
  final String name;
  final Object? url;
  final double size, radius;
  Widget _fallback(BuildContext context, {bool failed = false}) => Semantics(
    label: failed
        ? 'Profile photo unavailable. Showing initials.'
        : 'Profile initials',
    child: ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Center(
        child: Text(
          name.trim().isEmpty
              ? '?'
              : String.fromCharCode(name.trim().runes.first).toUpperCase(),
          style: TextStyle(fontSize: size * .36),
        ),
      ),
    ),
  );
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: SizedBox.square(
      dimension: size,
      child: url is String && (url as String).trim().isNotEmpty
          ? CachedNetworkImage(
              imageUrl: url as String,
              fit: BoxFit.cover,
              placeholder: (ctx, _) => _fallback(ctx),
              errorWidget: (ctx, _, _) => _fallback(ctx, failed: true),
            )
          : _fallback(context),
    ),
  );
}

class ProfileAvatarButton extends StatefulWidget {
  const ProfileAvatarButton({
    super.key,
    required this.userId,
    required this.name,
    required this.url,
    required this.refresh,
    this.picker,
    this.repository,
  });
  final String userId, name;
  final Object? url;
  final Future<void> Function() refresh;
  final AvatarPicker? picker;
  final ProfileRepository? repository;
  @override
  State<ProfileAvatarButton> createState() => _ProfileAvatarButtonState();
}

class _ProfileAvatarButtonState extends State<ProfileAvatarButton> {
  bool _opening = false;
  Future<void> _open() async {
    if (_opening) return;
    final lease = ProfileMediaLease(context);
    if (!lease.active || lease.account != widget.userId) return;
    setState(() => _opening = true);
    try {
      final changed = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => AvatarEditor(
            lease: lease,
            picker: widget.picker,
            repository: widget.repository,
          ),
        ),
      );
      if (changed == true && mounted && lease.active) {
        await widget.refresh();
      }
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) => Tooltip(
    message: 'Change profile photo',
    excludeFromSemantics: true,
    child: Semantics(
      button: true,
      excludeSemantics: true,
      onTap: _opening ? null : _open,
      label: 'Change profile photo',
      enabled: !_opening,
      child: InkWell(
        key: const ValueKey('change-profile-photo'),
        onTap: _opening ? null : _open,
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            ProfileAvatar(
              name: widget.name,
              url: widget.url,
              size: context.dsR(72).clamp(48.0, 96.0),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: ExcludeSemantics(
                child: CircleAvatar(
                  radius: context.dsR(13),
                  backgroundColor: const Color(0xFFFF4500),
                  foregroundColor: Colors.white,
                  child: Icon(Icons.edit_outlined, size: context.dsR(14)),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

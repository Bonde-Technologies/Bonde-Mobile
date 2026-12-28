import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';

/// Home greeting bar: profile avatar, a "Welcome back" greeting addressed to
/// [firstName], and a notification bell.
///
/// [avatarUrl] is nullable — `ProfileDto.avatarUrl` stays null until the user
/// uploads one — so the avatar falls back to [initials] on a brand-tinted
/// rounded square.
class HomeTopBar extends StatelessWidget {
  const HomeTopBar({
    super.key,
    required this.firstName,
    required this.initials,
    this.avatarUrl,
    this.onNotificationsTap,
    this.onProfileTap,
    this.hasUnreadNotifications = false,
  });

  final String firstName;

  /// Up to two characters, rendered when [avatarUrl] is absent.
  final String initials;
  final String? avatarUrl;
  final VoidCallback? onNotificationsTap;
  final VoidCallback? onProfileTap;
  final bool hasUnreadNotifications;

  static const double _avatarRadius = 20;
  static const double _bellSize = 44;
  static const double _bellRadius = 12;

  @override
  Widget build(BuildContext context) => Row(
    children: <Widget>[
      Semantics(
        label: 'Open profile',
        button: true,
        child: InkWell(
          onTap: onProfileTap,
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            width: 44,
            height: 44,
            child: Align(
              alignment: Alignment.centerLeft,
              child: _Avatar(url: avatarUrl, initials: initials),
            ),
          ),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              'Welcome back',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontFamily: 'Geist',
                fontSize: 12,
                height: 16 / 12,
                fontWeight: FontWeight.w400,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Hi, $firstName',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
                fontFamily: 'Geist',
                fontSize: 16,
                height: 24 / 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(width: 8),
      Semantics(
        label: hasUnreadNotifications
            ? 'Notifications, unread notifications'
            : 'Notifications',
        button: true,
        child: Material(
          color: Theme.of(context).colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(_bellRadius),
          child: InkWell(
            onTap: onNotificationsTap,
            borderRadius: BorderRadius.circular(_bellRadius),
            child: SizedBox(
              width: _bellSize,
              height: _bellSize,
              child: Center(
                child: Badge(
                  key: const ValueKey('notification-unread-indicator'),
                  isLabelVisible: hasUnreadNotifications,
                  backgroundColor: Brand.primary,
                  alignment: AlignmentDirectional.topEnd,
                  offset: Offset.zero,
                  child: Icon(
                    Icons.notifications_none_rounded,
                    color: Theme.of(context).colorScheme.onSurface,
                    size: 20,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.initials, this.url});

  final String initials;
  final String? url;

  @override
  Widget build(BuildContext context) {
    const diameter = HomeTopBar._avatarRadius * 2;

    return Container(
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(
        color: const Color(0xFF272227),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF232225)),
      ),
      clipBehavior: Clip.antiAlias,
      child: url == null || url!.isEmpty
          ? Center(
              child: Text(
                initials,
                style: const TextStyle(
                  color: Brand.onPrimaryContainer,
                  fontFamily: 'Geist',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          : CachedNetworkImage(
              imageUrl: url!,
              width: diameter,
              height: diameter,
              fit: BoxFit.cover,
              // A dead avatar URL must not leave a hole in the greeting bar.
              errorWidget: (_, _, _) => Center(
                child: Text(
                  initials,
                  style: const TextStyle(
                    color: Brand.onPrimaryContainer,
                    fontFamily: 'Geist',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
    );
  }
}

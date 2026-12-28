import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/responsive.dart';

/// Home greeting bar: profile avatar, a "Welcome back" greeting addressed to
/// [firstName], and a notification bell.
///
/// [avatarUrl] is nullable — `ProfileDto.avatarUrl` stays null until the user
/// uploads one — so the avatar falls back to [initials] on a brand-tinted
/// circle.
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
  static const double _bellSize = 42;
  static const double _bellRadius = 12;

  @override
  Widget build(BuildContext context) => Row(
    children: <Widget>[
      Semantics(
        label: 'Open profile',
        button: true,
        child: InkWell(
          onTap: onProfileTap,
          customBorder: const CircleBorder(),
          child: _Avatar(url: avatarUrl, initials: initials),
        ),
      ),
      SizedBox(width: context.dsW(12)),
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
                fontSize: context.dsSp(12),
                fontWeight: FontWeight.w400,
              ),
            ),
            SizedBox(height: context.dsH(2)),
            Text(
              firstName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
                fontSize: context.dsSp(16),
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
      SizedBox(width: context.dsW(12)),
      Semantics(
        label: hasUnreadNotifications
            ? 'Notifications, unread notifications'
            : 'Notifications',
        button: true,
        child: Material(
          color: Theme.of(context).colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(context.dsR(_bellRadius)),
          child: InkWell(
            onTap: onNotificationsTap,
            borderRadius: BorderRadius.circular(context.dsR(_bellRadius)),
            child: SizedBox(
              width: context.dsR(_bellSize),
              height: context.dsR(_bellSize),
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
                    size: context.dsW(20),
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
    final diameter = context.dsR(HomeTopBar._avatarRadius * 2);

    return Container(
      width: diameter,
      height: diameter,
      decoration: const BoxDecoration(
        color: Brand.primaryContainer,
        shape: BoxShape.circle,
      ),
      clipBehavior: Clip.antiAlias,
      child: url == null || url!.isEmpty
          ? Center(
              child: Text(
                initials,
                style: TextStyle(
                  color: Brand.onPrimaryContainer,
                  fontSize: context.dsSp(14),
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
                  style: TextStyle(
                    color: Brand.onPrimaryContainer,
                    fontSize: context.dsSp(14),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
    );
  }
}

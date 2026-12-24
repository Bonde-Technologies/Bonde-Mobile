import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../utils/responsive.dart';

/// System-style in-app notification banner shown on top of the app.
///
/// Mirrors how a platform push banner looks: a translucent, blurred card with
/// the app icon, a bold one-line title, a timestamp on the right and a
/// two-line body beneath. It is presented in the root overlay by the push
/// message listener while the app is in the foreground; background/terminated
/// pushes are still rendered by the OS notification tray.
class BondeNotificationBanner extends StatelessWidget {
  const BondeNotificationBanner({
    super.key,
    this.title,
    this.body,
    this.timeAgo = 'Just now',
    this.onTap,
  });

  /// Notification title; when absent only the body is shown.
  final String? title;

  /// Notification body; when absent only the title is shown.
  final String? body;

  /// Right-aligned relative timestamp (`Just now`, `34m ago`, ...).
  final String timeAgo;

  /// Tap handler — deep-links to the notification target when available.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final String? title = this.title;
    final String? body = this.body;
    if ((title == null || title.isEmpty) && (body == null || body.isEmpty)) {
      return const SizedBox.shrink();
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          // Shadow lives outside the clip so the blurred card can cast it.
          borderRadius: BorderRadius.circular(context.dsR(22)),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Colors.black54,
              blurRadius: 18,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(context.dsR(22)),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: context.dsW(14),
                vertical: context.dsH(12),
              ),
              decoration: BoxDecoration(
                color: Brand.bannerSurface,
                borderRadius: BorderRadius.circular(context.dsR(22)),
                border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const _AppIconThumbnail(),
                  SizedBox(width: context.dsW(14)),
                  Expanded(
                    child: Column(
                      // A banner sits in a full-screen overlay. Shrink-wrap the
                      // text so the sliding card cannot cover the entire page.
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            if (title != null && title.isNotEmpty) ...<Widget>[
                              Expanded(
                                child: Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: context.dsSp(17),
                                    height: 1.2,
                                    letterSpacing: -0.2,
                                    fontWeight: FontWeight.w800,
                                    color: Brand.onSurface,
                                  ),
                                ),
                              ),
                              SizedBox(width: context.dsW(8)),
                            ],
                            Padding(
                              padding: EdgeInsets.only(top: context.dsH(2)),
                              child: Text(
                                timeAgo,
                                style: TextStyle(
                                  fontSize: context.dsSp(14),
                                  fontWeight: FontWeight.w500,
                                  color: Brand.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (body != null && body.isNotEmpty) ...<Widget>[
                          SizedBox(height: context.dsH(4)),
                          Text(
                            body,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: context.dsSp(15),
                              height: 1.3,
                              color: Brand.onSurface.withValues(alpha: 0.9),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Rounded app-icon thumbnail (the Bonde favicon) leading the banner.
class _AppIconThumbnail extends StatelessWidget {
  const _AppIconThumbnail();

  @override
  Widget build(BuildContext context) => Container(
    width: context.dsW(48),
    height: context.dsW(48),
    decoration: BoxDecoration(
      color: Brand.bannerSurface,
      borderRadius: BorderRadius.circular(context.dsR(12)),
      border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(context.dsR(12)),
      child: Image.asset(
        'assets/icons/favicon.png',
        width: context.dsW(48),
        height: context.dsW(48),
        fit: BoxFit.cover,
      ),
    ),
  );
}

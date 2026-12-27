import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_back_button.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:bonde/core/widgets/bonde_refreshable.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'package:bonde/core/widgets/bonde_screen_background.dart';
import 'package:bonde/core/widgets/skeleton.dart';
import '../data/profile_repository.dart';
export 'package:bonde/core/utils/responsive.dart';
export 'package:bonde/core/widgets/bonde_button.dart';
export 'package:bonde/core/widgets/bonde_text_field.dart';

String profileError(Object e) => e is ApiFailure
    ? e.message
    : e is FormatException
    ? e.message
    : 'Unable to complete this request. Please try again.';
void profileMessage(BuildContext context, String message) =>
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
Future<T?> profileSheet<T>(
  BuildContext context,
  Widget child, {
  String? title,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF1B1B1D)
      : Theme.of(context).colorScheme.surface,
  showDragHandle: false,
  constraints: BoxConstraints(
    maxHeight: MediaQuery.sizeOf(context).height * .8,
    maxWidth: BondeMetrics.maxContentWidth,
  ),
  builder: (context) => SafeArea(
    child: Padding(
      padding: EdgeInsets.only(
        left: context.dsW(20),
        right: context.dsW(20),
        bottom: MediaQuery.viewInsetsOf(context).bottom + context.dsH(20),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, size: 20),
                ),
                if (title != null)
                  Expanded(
                    child: Text(
                      title,
                      textAlign: TextAlign.end,
                      style: TextStyle(fontSize: context.dsSp(12)),
                    ),
                  ),
              ],
            ),
            child,
          ],
        ),
      ),
    ),
  ),
);

/// Shared layout for profile pages, with refresh working in loading/error/empty states.
class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    required this.title,
    required this.load,
    required this.builder,
    this.showHeader = true,
    this.footer,
    this.background,
  });
  final String title;
  final Widget? background;
  final Widget Function(
    BuildContext,
    Map<String, dynamic>,
    ProfileRepository,
    Future<void> Function(),
  )?
  footer;
  final bool showHeader;
  final Future<Map<String, dynamic>> Function(ProfileRepository) load;
  final Widget Function(
    BuildContext,
    Map<String, dynamic>,
    ProfileRepository,
    Future<void> Function(),
  )
  builder;
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final repository = ProfileRepository(getIt<ApiClient>());
  Map<String, dynamic>? data;
  String? error;
  int generation = 0;
  @override
  void initState() {
    super.initState();
    refresh();
  }

  Future<void> refresh() async {
    final request = ++generation;
    try {
      final next = await widget.load(repository);
      if (mounted && request == generation) {
        setState(() {
          data = next;
          error = null;
        });
      }
    } catch (e) {
      if (mounted && request == generation) {
        setState(() => error = profileError(e));
      }
    }
  }

  @override
  Widget build(BuildContext context) => BondeScaffold(
    title: widget.showHeader ? widget.title : null,
    showBack: widget.showHeader,
    leading: widget.showHeader
        ? Center(
            child: BondeBackButton(
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(AppRoutes.home);
                }
              },
            ),
          )
        : null,
    background:
        widget.background ??
        BondeSolidBackground(
          color: Theme.of(context).brightness == Brightness.dark
              ? const Color(0xFF121212)
              : Theme.of(context).scaffoldBackgroundColor,
        ),
    toolbarHeight: context.dsH(76),
    titleStyle: TextStyle(
      fontSize: context.dsSp(16),
      fontWeight: FontWeight.w500,
    ),
    bottomNavigationBar: data != null && widget.footer != null
        ? SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                context.dsW(20),
                context.dsH(8),
                context.dsW(20),
                context.dsH(20),
              ),
              child: widget.footer!(context, data!, repository, refresh),
            ),
          )
        : null,
    body: BondeRefreshable(
      onRefresh: refresh,
      padding: EdgeInsets.all(context.dsW(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (error != null) ...[
            ProfileNotice(error!),
            BondeButton.text(onPressed: refresh, label: 'Try again'),
          ],
          if (data != null)
            widget.builder(context, data!, repository, refresh)
          else if (error == null)
            for (var i = 0; i < 6; i++)
              Padding(
                padding: EdgeInsets.only(bottom: context.dsH(16)),
                child: SkeletonBox(
                  height: context.dsH(i == 0 ? 120 : 64),
                  radius: context.dsR(16),
                ),
              ),
        ],
      ),
    ),
  );
}

class ProfileGroup extends StatelessWidget {
  const ProfileGroup({
    super.key,
    this.title,
    this.dividers = false,
    this.uppercaseTitle = true,
    required this.children,
  });
  final String? title;
  final bool dividers, uppercaseTitle;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: context.dsH(22)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null)
          Padding(
            padding: EdgeInsets.only(bottom: context.dsH(10)),
            child: Text(
              uppercaseTitle ? title!.toUpperCase() : title!,
              style: TextStyle(
                fontSize: context.dsSp(12),
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                letterSpacing: .8,
              ),
            ),
          ),
        Container(
          decoration: BoxDecoration(
            color: Theme.of(context).brightness == Brightness.dark
                ? const Color(0xFF1B1B1D)
                : Theme.of(context).colorScheme.surfaceContainer,
            borderRadius: BorderRadius.circular(context.dsR(16)),
            border: Border.all(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (dividers && i > 0)
                  Divider(
                    height: 1,
                    indent: context.dsW(16),
                    endIndent: context.dsW(16),
                    color: Theme.of(context).colorScheme.outlineVariant,
                  ),
                children[i],
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

class ProfileTile extends StatelessWidget {
  const ProfileTile(
    this.title, {
    super.key,
    this.icon,
    this.iconData,
    this.personalDetail = false,
    this.subtitle,
    this.value,
    this.onTap,
    this.trailing,
    this.danger = false,
  });
  final String title;
  final String? icon, subtitle, value;
  final IconData? iconData;
  final bool personalDetail;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool danger;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(context.dsR(16)),
    child: Padding(
      padding: EdgeInsets.symmetric(
        horizontal: context.dsW(16),
        vertical: context.dsH(12),
      ),
      child: Row(
        children: [
          if (icon != null || iconData != null) ...[
            if (iconData != null)
              Icon(iconData, size: context.dsR(20))
            else
              Image.asset(
                'assets/icons/profile/$icon.png',
                width: context.dsR(20),
                height: context.dsR(20),
              ),
            SizedBox(width: context.dsW(12)),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: context.dsSp(personalDetail ? 12 : 14),
                    fontWeight: FontWeight.w500,
                    color: danger
                        ? Theme.of(context).colorScheme.error
                        : personalDetail
                        ? Theme.of(context).colorScheme.onSurfaceVariant
                        : null,
                  ),
                ),
                if (subtitle != null)
                  Padding(
                    padding: EdgeInsets.only(top: context.dsH(4)),
                    child: Text(
                      subtitle!,
                      style: TextStyle(
                        fontSize: context.dsSp(personalDetail ? 14 : 12),
                        color: personalDetail
                            ? Theme.of(context).colorScheme.onSurface
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (value != null)
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth:
                    (MediaQuery.sizeOf(
                      context,
                    ).width.clamp(0, BondeMetrics.maxContentWidth)) *
                    .42,
              ),
              child: Padding(
                padding: EdgeInsets.only(left: context.dsW(8)),
                child: Text(
                  value!,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontSize: context.dsSp(12),
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          if (trailing != null)
            trailing!
          else if (onTap != null)
            Icon(
              Icons.chevron_right,
              size: context.dsR(18),
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
        ],
      ),
    ),
  );
}

class ProfileNotice extends StatelessWidget {
  const ProfileNotice(this.text, {super.key, this.title, this.icon});
  final String text;
  final String? title, icon;
  @override
  Widget build(BuildContext context) => Container(
    margin: EdgeInsets.only(bottom: context.dsH(20)),
    padding: EdgeInsets.all(context.dsW(14)),
    decoration: BoxDecoration(
      color: const Color(0xFFF87933).withValues(alpha: .09),
      borderRadius: BorderRadius.circular(context.dsR(12)),
      border: Border.all(color: const Color(0xFFF87933).withValues(alpha: .3)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (icon != null)
          Image.asset(
            'assets/icons/profile/$icon.png',
            width: context.dsR(20),
            height: context.dsR(20),
            color: const Color(0xFFFF4500),
          )
        else
          Icon(
            Icons.info_outline,
            size: context.dsR(18),
            color: const Color(0xFFF87933),
          ),
        SizedBox(width: context.dsW(10)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (title != null) ...[
                Text(
                  title!,
                  style: TextStyle(
                    fontSize: context.dsSp(14),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: context.dsH(6)),
              ],
              Text(
                text,
                style: TextStyle(
                  fontSize: context.dsSp(12),
                  height: 1.5,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class ProfileCopy extends StatelessWidget {
  const ProfileCopy(this.text, {super.key, this.heading = false});
  final String text;
  final bool heading;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: context.dsH(16)),
    child: Text(
      text,
      style: TextStyle(
        fontSize: context.dsSp(heading ? 20 : 12),
        height: 1.5,
        fontWeight: heading ? FontWeight.w600 : FontWeight.normal,
        color: heading ? null : Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}

/// Checkmarked benefit or requirement row used by the profile references.
class ProfileCheckRow extends StatelessWidget {
  const ProfileCheckRow(
    this.text, {
    super.key,
    this.satisfied = true,
    this.accent = false,
  });
  final String text;
  final bool satisfied, accent;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(
      horizontal: context.dsW(16),
      vertical: context.dsH(10),
    ),
    child: Row(
      children: [
        Icon(
          Icons.check,
          size: context.dsR(20),
          color: satisfied && accent
              ? Colors.deepOrange
              : Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        SizedBox(width: context.dsW(12)),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: context.dsSp(12),
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    ),
  );
}

/// Compact visual switch with a full touch target for profile preferences.
class ProfileSwitch extends StatelessWidget {
  const ProfileSwitch({
    super.key,
    required this.value,
    required this.onChanged,
  });
  final bool value;
  final ValueChanged<bool>? onChanged;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 48,
    height: 48,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onChanged == null ? null : () => onChanged!(!value),
      child: Center(
        child: Transform.scale(
          scale: .7,
          child: Switch.adaptive(
            activeThumbColor: Colors.white,
            activeTrackColor: const Color(0xFFFF4500),
            value: value,
            onChanged: onChanged,
          ),
        ),
      ),
    ),
  );
}

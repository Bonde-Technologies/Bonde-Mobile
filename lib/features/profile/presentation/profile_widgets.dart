import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/di.dart';
import '../../../core/errors/api_failure.dart';
import '../../../core/models/session_state.dart';
import '../../../core/network/api_client.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/bonde_back_button.dart';
import '../../../core/widgets/bonde_refreshable.dart';
import '../../../core/widgets/bonde_scaffold.dart';
import '../../../core/widgets/bonde_screen_background.dart';
import '../../../core/widgets/skeleton.dart';
import '../data/profile_repository.dart';
import '../data/profile_request_scope.dart';
import 'profile_actions.dart';
import 'profile_button.dart';
import 'profile_preferences.dart';

export '../../../core/utils/responsive.dart';
export '../../../core/widgets/bonde_button.dart';
export '../../../core/widgets/bonde_text_field.dart';
export 'profile_actions.dart';
export 'profile_button.dart';

String profileError(Object e) => e is ProfileRequestRetired
    ? 'Your session changed. Reopen this screen to continue.'
    : e is ApiFailure
    ? e.message
    : e is FormatException
    ? e.message
    : 'Unable to complete this request. Please try again.';
void profileMessage(BuildContext context, String message) {
  if (!context.mounted || (profileAction != null && !profileAction!.active)) {
    return;
  }
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        message,
        style: const TextStyle(
          fontFamily: 'Geist',
          fontFamilyFallback: ['Inter'],
        ),
      ),
    ),
  );
}

Future<T?> profileSheet<T>(
  BuildContext context,
  Widget child, {
  String? title,
  bool scrollBody = true,
}) => profileNavigate<T>(
  context,
  () => showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF1B1B1D)
        : Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    constraints: BoxConstraints(
      maxHeight:
          MediaQuery.sizeOf(context).height - MediaQuery.paddingOf(context).top,
      maxWidth: BondeMetrics.maxContentWidth,
    ),
    builder: (context) => SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          8,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                tooltip: 'Close',
                onPressed: () {
                  final route = ModalRoute.of(context);
                  if (route?.isCurrent == true) Navigator.pop(context);
                },
                icon: const Icon(Icons.close, size: 20),
              ),
            ),
            if (title != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            Flexible(
              child: scrollBody ? SingleChildScrollView(child: child) : child,
            ),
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
    this.backFallback = AppRoutes.home,
    this.titleBuilder,
    required this.load,
    required this.builder,
    this.showHeader = true,
    this.footer,
    this.background,
  });
  final String title;
  final String Function(Map<String, dynamic>)? titleBuilder;
  final Widget? background;
  final Widget Function(
    BuildContext,
    Map<String, dynamic>,
    ProfileRepository,
    Future<void> Function(),
  )?
  footer;
  final bool showHeader;
  final String backFallback;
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
  late final session = profileSession(context);
  late final int? revision;
  late final String? account = _account();
  late final repository = ProfileRepository(
    getIt<ApiClient>(),
    scope: ProfileRequestScope(() => mounted && _sameAccount, account: account),
  );
  StreamSubscription<dynamic>? subscription;
  String? _account() {
    final state = session?.state;
    return state is SessionAuthenticated ? state.user?.id : null;
  }

  bool retired = false;
  bool get _sameAccount {
    final state = session?.state;
    return !retired &&
        session?.enrollmentRevision == revision &&
        account != null &&
        session?.isClosed == false &&
        state is SessionAuthenticated &&
        state.user?.id == account &&
        state.user?.isEmailVerified == true &&
        state.passcodeSet == true &&
        (!state.isRestoredSession || state.passcodeUnlocked);
  }

  @override
  void dispose() {
    generation++;
    subscription?.cancel();
    super.dispose();
  }

  Map<String, dynamic>? data;
  String? error;
  int generation = 0;
  @override
  void initState() {
    super.initState();
    revision = session?.enrollmentRevision;
    subscription = session?.stream.listen((_) {
      if (!_sameAccount && mounted) {
        generation++;
        setState(() {
          retired = true;
          data = null;
          error = null;
        });
      }
    });
    refresh();
  }

  Future<void> refresh() async {
    final request = ++generation;
    try {
      final upstream = ProfileRequestScope.current;
      final readScope = ProfileRequestScope(
        () => repository.scope!.isCurrent() && (upstream?.isCurrent() ?? true),
        account: account,
      );
      final next = await readScope.run(() => widget.load(repository));
      if (mounted && _sameAccount && request == generation) {
        setState(() {
          data = next;
          error = null;
        });
      }
    } catch (e) {
      if (mounted && _sameAccount && request == generation) {
        setState(() => error = profileError(e));
      }
    }
  }

  @override
  Widget build(BuildContext context) => BondeScaffold(
    title: widget.showHeader
        ? (data != null && _sameAccount
              ? widget.titleBuilder?.call(data!) ?? widget.title
              : widget.title)
        : null,
    showBack: widget.showHeader,
    leading: widget.showHeader
        ? Center(
            child: BondeBackButton(
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(widget.backFallback);
                }
              },
            ),
          )
        : null,
    background:
        widget.background ??
        BondeSolidBackground(
          color: Theme.of(context).brightness == Brightness.dark
              ? const Color(0xFF141313)
              : Theme.of(context).scaffoldBackgroundColor,
        ),
    toolbarHeight: 76.0,
    titleStyle: const TextStyle(fontSize: 16.0, fontWeight: FontWeight.w500),
    bottomNavigationBar: _sameAccount && data != null && widget.footer != null
        ? SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20.0),
              child: widget.footer!(context, data!, repository, refresh),
            ),
          )
        : null,
    body: BondeRefreshable(
      onRefresh: refresh,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!_sameAccount)
            const ProfileNotice(
              'Your session changed. Reopen Profile to continue.',
            ),
          if (_sameAccount && error != null) ...[
            ProfileNotice(error!),
            ProfileButton.text(onPressed: refresh, label: 'Try again'),
          ],
          if (_sameAccount && data != null)
            widget.builder(context, data!, repository, refresh)
          else if (_sameAccount && error == null)
            for (var i = 0; i < 6; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 16.0),
                child: SkeletonBox(
                  height: context.dsH(i == 0 ? 120 : 64),
                  radius: 16.0,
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
    padding: const EdgeInsets.only(bottom: 22.0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10.0),
            child: Text(
              uppercaseTitle ? title!.toUpperCase() : title!,
              style: TextStyle(
                fontSize: 12.0,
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
            borderRadius: BorderRadius.circular(16),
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
                    indent: 16.0,
                    endIndent: 16.0,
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
  final FutureOr<void> Function()? onTap;
  final Widget? trailing;
  final bool danger;
  @override
  Widget build(BuildContext context) {
    final stackTrailing =
        trailing != null && MediaQuery.textScalerOf(context).scale(14) > 20;
    return InkWell(
      onTap: onTap == null ? null : () => runProfileAction(context, onTap!),
      borderRadius: BorderRadius.circular(16.0),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        child: Row(
          children: [
            if (icon != null || iconData != null) ...[
              if (iconData != null)
                Icon(iconData, size: 20.0)
              else
                Image.asset(
                  'assets/icons/profile/$icon.png',
                  color: Theme.of(context).brightness == Brightness.light
                      ? Theme.of(context).colorScheme.onSurfaceVariant
                      : null,
                  width: 20.0,
                  height: 20.0,
                ),
              const SizedBox(width: 12.0),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: personalDetail ? 12 : 14,
                      fontWeight: FontWeight.w500,
                      color: danger
                          ? Theme.of(context).colorScheme.error
                          : personalDetail
                          ? Theme.of(context).colorScheme.onSurfaceVariant
                          : null,
                    ),
                  ),
                  if (value != null &&
                      (MediaQuery.textScalerOf(context).scale(1) > 1.4 ||
                          MediaQuery.sizeOf(context).width < 350))
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(value!, style: const TextStyle(fontSize: 12)),
                    ),
                  if (subtitle != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4.0),
                      child: Text(
                        subtitle!,
                        style: TextStyle(
                          fontSize: personalDetail ? 14 : 12,
                          color: personalDetail
                              ? Theme.of(context).colorScheme.onSurface
                              : Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  if (stackTrailing)
                    Align(
                      alignment: Alignment.centerRight,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: trailing!,
                      ),
                    ),
                ],
              ),
            ),
            if (value != null &&
                MediaQuery.textScalerOf(context).scale(1) <= 1.4 &&
                MediaQuery.sizeOf(context).width >= 350)
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth:
                      (MediaQuery.sizeOf(
                        context,
                      ).width.clamp(0, BondeMetrics.maxContentWidth)) *
                      .42,
                ),
                child: Padding(
                  padding: const EdgeInsets.only(left: 8.0),
                  child: Text(
                    value!,
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      fontSize: 12.0,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            if (trailing != null && !stackTrailing)
              trailing!
            else if (trailing == null && onTap != null)
              Icon(
                Icons.chevron_right,
                size: 18.0,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
          ],
        ),
      ),
    );
  }
}

class ProfileNotice extends StatelessWidget {
  const ProfileNotice(this.text, {super.key, this.title, this.icon});
  final String text;
  final String? title, icon;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 20.0),
    padding: const EdgeInsets.all(14.0),
    decoration: BoxDecoration(
      color: const Color(0xFFF87933).withValues(alpha: .09),
      borderRadius: BorderRadius.circular(12.0),
      border: Border.all(color: const Color(0xFFF87933).withValues(alpha: .3)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (icon != null)
          Image.asset(
            'assets/icons/profile/$icon.png',
            width: 20.0,
            height: 20.0,
            color: const Color(0xFFFF4500),
          )
        else
          const Icon(Icons.info_outline, size: 18.0, color: Color(0xFFF87933)),
        const SizedBox(width: 10.0),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (title != null) ...[
                Text(
                  title!,
                  style: const TextStyle(
                    fontSize: 14.0,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6.0),
              ],
              Text(
                text,
                style: TextStyle(
                  fontSize: 12.0,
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
    padding: const EdgeInsets.only(bottom: 16.0),
    child: Text(
      text,
      style: TextStyle(
        fontSize: heading ? 20 : 12,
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
    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
    child: Row(
      children: [
        Icon(
          Icons.check,
          size: 20.0,
          color: satisfied && accent
              ? Colors.deepOrange
              : Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 12.0),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12.0,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    ),
  );
}

/// Compact visual switch with a full touch target for profile preferences.
class ProfileSwitch extends StatefulWidget {
  const ProfileSwitch({
    super.key,
    required this.value,
    required this.onChanged,
  });
  final bool value;
  final FutureOr<void> Function(bool)? onChanged;
  @override
  State<ProfileSwitch> createState() => _ProfileSwitchState();
}

class _ProfileSwitchState extends State<ProfileSwitch> {
  bool busy = false;
  Future<void> change(bool value) async {
    if (busy || widget.onChanged == null) return;
    setState(() => busy = true);
    try {
      await runProfileAction(context, () => widget.onChanged!(value));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 48,
    height: 48,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: busy || widget.onChanged == null
          ? null
          : () => change(!widget.value),
      child: Center(
        child: Transform.scale(
          scale: .7,
          child: Switch.adaptive(
            activeThumbColor: Colors.white,
            activeTrackColor: const Color(0xFFFF4500),
            value: widget.value,
            onChanged: busy || widget.onChanged == null ? null : change,
          ),
        ),
      ),
    ),
  );
}

Future<void> profilePreferencesUpdate(Map<String, dynamic> values) {
  ProfileRequestScope.current?.check();
  return ProfilePreferences.instance.update(values);
}

Future<void> profileLocal(String key, dynamic value) =>
    profilePreferencesUpdate({key: value});

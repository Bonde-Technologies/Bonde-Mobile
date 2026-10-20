import 'package:flutter/material.dart';

import '../utils/responsive.dart';
import 'bonde_app_bar.dart';
import 'bonde_screen_background.dart';

/// Bonde page skeleton: brand scaffold with optional app bar and safe area.
///
/// The bottom navigation bar is owned by the app shell (see `_AppShell` in the
/// router), so pages built with this widget automatically appear above it.
class BondeScaffold extends StatelessWidget {
  const BondeScaffold({
    super.key,
    required this.body,
    this.title,
    this.titleStyle,
    this.toolbarHeight = kToolbarHeight,
    this.actions = const <Widget>[],
    this.leading,
    this.centerTitle = true,
    this.showBack = true,
    this.background,
    this.bottomNavigationBar,
    this.floatingActionButton,
    this.resizeToAvoidBottomInset = true,
  });

  final Widget body;
  final String? title;
  final TextStyle? titleStyle;
  final double toolbarHeight;
  final List<Widget> actions;
  final Widget? leading;
  final bool centerTitle;
  final bool showBack;
  final Widget? bottomNavigationBar;
  final Widget? floatingActionButton;
  final bool resizeToAvoidBottomInset;

  /// Full-bleed backdrop painted behind [body]. Defaults to a solid app
  /// background; pass a [BondeBlurBackground] to layer the blurred glare.
  final Widget? background;

  bool get _hasAppBar =>
      title != null || actions.isNotEmpty || leading != null || showBack;

  @override
  Widget build(BuildContext context) {
    // On wide screens keep page content in an intentional, readable column
    // instead of stretching edge-to-edge. The nav bar below stays full-width.
    final Widget content = SafeArea(
      top: true,
      bottom: true,
      child: BondeMetrics.isTablet(context)
          ? Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: BondeMetrics.maxContentWidth,
                ),
                child: body,
              ),
            )
          : body,
    );

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      // Tapping anywhere outside an input field dismisses the keyboard.
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: Scaffold(
        appBar: _hasAppBar
            ? BondeAppBar(
                title: title,
                titleStyle: titleStyle,
                toolbarHeight: toolbarHeight,
                leading: leading,
                actions: actions,
                centerTitle: centerTitle,
                showBack: showBack,
              )
            : null,
        body: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            background ?? const BondeSolidBackground(),
            content,
          ],
        ),
        bottomNavigationBar: bottomNavigationBar,
        floatingActionButton: floatingActionButton,
        resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      ),
    );
  }
}

import 'package:flutter/material.dart';

import 'bonde_app_bar.dart';

/// Bonde page skeleton: brand scaffold with optional app bar and safe area.
///
/// The bottom navigation bar is owned by the app shell (see `_AppShell` in the
/// router), so pages built with this widget automatically appear above it.
class BondeScaffold extends StatelessWidget {
  const BondeScaffold({
    super.key,
    required this.body,
    this.title,
    this.actions = const <Widget>[],
    this.leading,
    this.centerTitle = false,
    this.showBack = true,
    this.bottomNavigationBar,
    this.floatingActionButton,
    this.resizeToAvoidBottomInset = true,
  });

  final Widget body;
  final String? title;
  final List<Widget> actions;
  final Widget? leading;
  final bool centerTitle;
  final bool showBack;
  final Widget? bottomNavigationBar;
  final Widget? floatingActionButton;
  final bool resizeToAvoidBottomInset;

  bool get _hasAppBar =>
      title != null || actions.isNotEmpty || leading != null || showBack;

  @override
  Widget build(BuildContext context) {
    final Widget padded = SafeArea(top: _hasAppBar, bottom: true, child: body);

    return Scaffold(
      appBar: _hasAppBar
          ? BondeAppBar(
              title: title,
              leading: leading,
              actions: actions,
              centerTitle: centerTitle,
              showBack: showBack,
            )
          : null,
      body: padded,
      bottomNavigationBar: bottomNavigationBar,
      floatingActionButton: floatingActionButton,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
    );
  }
}

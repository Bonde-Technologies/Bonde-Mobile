import 'package:flutter/material.dart';

import 'bonde_back_button.dart';

/// Bonde app bar: brand background, optional back button, centered/titled.
class BondeAppBar extends StatelessWidget implements PreferredSizeWidget {
  const BondeAppBar({
    super.key,
    this.title,
    this.titleStyle,
    this.toolbarHeight = kToolbarHeight,
    this.leading,
    this.actions = const <Widget>[],
    this.centerTitle = true,
    this.showBack = true,
  });

  final String? title;
  final TextStyle? titleStyle;
  final double toolbarHeight;
  final Widget? leading;
  final List<Widget> actions;
  final bool centerTitle;
  final bool showBack;

  @override
  Size get preferredSize => Size.fromHeight(toolbarHeight);

  @override
  Widget build(BuildContext context) => AppBar(
    automaticallyImplyLeading: false,
    toolbarHeight: toolbarHeight,
    title: title == null ? null : Text(title!, style: titleStyle),
    leading:
        leading ??
        (showBack && Navigator.of(context).canPop()
            ? const Center(child: BondeBackButton())
            : null),
    actions: actions,
    centerTitle: centerTitle,
  );
}

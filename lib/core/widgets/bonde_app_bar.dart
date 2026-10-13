import 'package:flutter/material.dart';

import 'bonde_back_button.dart';

/// Bonde app bar: brand background, optional back button, centered/titled.
class BondeAppBar extends StatelessWidget implements PreferredSizeWidget {
  const BondeAppBar({
    super.key,
    this.title,
    this.leading,
    this.actions = const <Widget>[],
    this.centerTitle = true,
    this.showBack = true,
  });

  final String? title;
  final Widget? leading;
  final List<Widget> actions;
  final bool centerTitle;
  final bool showBack;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) => AppBar(
    automaticallyImplyLeading: false,
    title: title == null ? null : Text(title!),
    leading:
        leading ??
        (showBack && Navigator.of(context).canPop()
            ? const Center(child: BondeBackButton())
            : null),
    actions: actions,
    centerTitle: centerTitle,
  );
}

import 'package:flutter/material.dart';
import '../utils/responsive.dart';

/// Circular passcode key shared by session unlock and profile security flows.
class BondePasscodeKey extends StatelessWidget {
  const BondePasscodeKey({
    super.key,
    required this.onTap,
    required this.child,
    this.size = 76,
  });
  final VoidCallback? onTap;
  final Widget child;
  final double size;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    customBorder: const CircleBorder(),
    child: Container(
      width: context.dsR(size),
      height: context.dsR(size),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? const Color(0xFF232122)
            : Theme.of(context).colorScheme.surfaceContainerHighest,
        shape: BoxShape.circle,
      ),
      child: child,
    ),
  );
}

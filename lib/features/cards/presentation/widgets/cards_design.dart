import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/bonde_scaffold.dart';
import '../../../../core/widgets/error_view.dart';

/// Styling is local to Cards; shared controls in other segments keep their theme.
class CardsDesign extends StatelessWidget {
  const CardsDesign({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFF303033)),
    );
    return Theme(
      data: base.copyWith(
        textTheme: base.textTheme.apply(fontFamilyFallback: const ['Inter']),
        inputDecorationTheme: base.inputDecorationTheme.copyWith(
          border: border,
          enabledBorder: border,
          focusedBorder: border.copyWith(
            borderSide: const BorderSide(color: Brand.primary),
          ),
          fillColor: const Color(0xFF19191B),
          hintStyle: const TextStyle(
            fontFamily: 'Geist',
            fontSize: 14,
            color: Brand.onSurfaceVariant,
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: (base.filledButtonTheme.style ?? const ButtonStyle()).merge(
            FilledButton.styleFrom(
              textStyle: const TextStyle(
                fontFamily: 'Geist',
                fontFamilyFallback: ['Inter'],
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
              minimumSize: const Size(0, 48),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shape: const StadiumBorder(),
            ),
          ),
        ),
        switchTheme: SwitchThemeData(
          thumbColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected)
                ? Colors.white
                : const Color(0xFFB9B9BC),
          ),
          trackColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected)
                ? Brand.primary
                : const Color(0xFF37373A),
          ),
          trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        ),
      ),
      child: child,
    );
  }
}

InputDecoration cardSearchDecoration(String hint, {Widget? suffix}) =>
    InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: const Color(0xFF1B1B1D),
      prefixIcon: const Icon(Icons.search, size: 18),
      suffixIcon: suffix,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF242426)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF242426)),
      ),
    );

class CardsFailureView extends StatelessWidget {
  const CardsFailureView({
    super.key,
    required this.message,
    required this.onRetry,
  });
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, box) => SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: box.maxHeight),
        child: ErrorView(message: message, onRetry: onRetry),
      ),
    ),
  );
}

class CardsScaffold extends StatelessWidget {
  const CardsScaffold({
    super.key,
    required this.body,
    this.title,
    this.leading,
    this.actions = const [],
    this.bottomNavigationBar,
    this.centerTitle = true,
  });
  final Widget body;
  final String? title;
  final Widget? leading, bottomNavigationBar;
  final List<Widget> actions;
  final bool centerTitle;
  @override
  Widget build(BuildContext context) => CardsDesign(
    child: BondeScaffold(
      title: title,
      leading: leading,
      actions: actions,
      body: body,
      bottomNavigationBar: bottomNavigationBar,
      centerTitle: centerTitle,
    ),
  );
}

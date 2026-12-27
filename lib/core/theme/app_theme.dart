import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../utils/responsive.dart';
import 'app_palette.dart';


/// Central ThemeData factory for the account’s selected appearance.
abstract final class BondeTheme {
  static TextTheme _compactTextTheme(ThemeData base) {
    // ThemeData carries colors separately from the locale's font geometry.
    final theme = base.typography.englishLike.merge(base.textTheme);
    return theme
        .apply(
          fontFamily: 'Geist',
          fontFamilyFallback: const ['Inter'],
          fontSizeFactor: BondeMetrics.compactScale,
        )
        .copyWith(
          bodySmall: theme.bodySmall?.copyWith(
            fontFamily: 'Geist',
            fontFamilyFallback: const ['Inter'],
          ),
          labelMedium: theme.labelMedium?.copyWith(
            fontFamily: 'Geist',
            fontFamilyFallback: const ['Inter'],
          ),
          labelSmall: theme.labelSmall?.copyWith(
            fontFamily: 'Geist',
            fontFamilyFallback: const ['Inter'],
          ),
        );
  }

  static const ColorScheme _darkScheme = ColorScheme.dark(
    primary: Brand.primary,
    onPrimary: Brand.onPrimary,
    primaryContainer: Brand.primaryContainer,
    onPrimaryContainer: Brand.onPrimaryContainer,
    secondary: Brand.secondary,
    onSecondary: Color(0xFF3A0E00),
    secondaryContainer: Color(0xFF2B1205),
    onSecondaryContainer: Color(0xFFFFD8C7),
    error: Brand.error,
    onError: Color(0xFF330000),
    errorContainer: Color(0xFF3D0707),
    onErrorContainer: Color(0xFFFFCDD2),
    surface: Brand.surface,
    onSurface: Brand.onSurface,
    onSurfaceVariant: Brand.onSurfaceVariant,
    outline: Brand.outline,
    outlineVariant: Color(0xFF262626),
    surfaceContainerLowest: Color(0xFF0A0A0A),
    surfaceContainerLow: Color(0xFF171717),
    surfaceContainer: Color(0xFF1E1E1E),
    surfaceContainerHigh: Color(0xFF2A2A2A),
    surfaceContainerHighest: Color(0xFF333333),
    inverseSurface: Brand.onSurface,
    inversePrimary: Color(0xFFFFB38F),
  );

  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: Brand.primary,
        brightness: Brightness.light,
      ),
      fontFamily: 'Geist',
      fontFamilyFallback: const ['Inter'],
    );
    return base.copyWith(
      textTheme: _compactTextTheme(base),
      scaffoldBackgroundColor: const Color(0xFFF8F8FA),
      extensions: [
        dark().extension<AppColors>()!.copyWith(
          surfaceRaised: base.colorScheme.surfaceContainer,
          surfacePopup: base.colorScheme.surfaceContainerHigh,
          border: base.colorScheme.outline,
        ),
      ],
      filledButtonTheme: dark().filledButtonTheme,
      appBarTheme: AppBarTheme(
        titleTextStyle: _compactTextTheme(base).titleLarge,
        backgroundColor: const Color(0xFFF8F8FA),
        foregroundColor: base.colorScheme.onSurface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: dark().outlinedButtonTheme.style?.copyWith(
          foregroundColor: WidgetStatePropertyAll(base.colorScheme.primary),
          side: WidgetStatePropertyAll(
            BorderSide(color: base.colorScheme.outline),
          ),
        ),
      ),
    );
  }

  static ThemeData dark() {
    const scheme = _darkScheme;
    const colors = AppColors(
      brand: Brand.primary,
      brandContainer: Brand.primaryContainer,
      brandOnContainer: Brand.onPrimaryContainer,
      accent: Brand.secondary,
      success: Brand.success,
      successContainer: Color(0xFF0E331F),
      error: Brand.error,
      errorContainer: Color(0xFF3D0707),
      warning: Brand.warning,
      warningContainer: Color(0xFF33240A),
      info: Brand.info,
      infoContainer: Color(0xFF0A2A38),
      surfaceRaised: Brand.surfaceContainer,
      surfacePopup: Brand.surfaceContainerHigh,
      border: Brand.outline,
      scrim: Color(0x8A000000),
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: Brand.background,
    );

    return base.copyWith(
      extensions: <ThemeExtension<dynamic>>[colors],
      textTheme: _compactTextTheme(
        base,
      ).apply(bodyColor: Brand.onSurface, displayColor: Brand.onSurface),
      appBarTheme: AppBarTheme(
        titleTextStyle: _compactTextTheme(base).titleLarge,
        backgroundColor: Brand.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        foregroundColor: Brand.onSurface,
      ),
      cardTheme: CardThemeData(
        color: Brand.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: Brand.primary,
          foregroundColor: Brand.onPrimary,
          disabledBackgroundColor: Brand.primaryDarker,
          disabledForegroundColor: Brand.onPrimary.withValues(alpha: 0.7),
          // No `minimumSize` here on purpose: a fixed pixel height clips the
          // label as soon as the platform font grows. `BondeButton` derives its
          // own minimum from the scaled font size instead.
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          // Size is set per-instance by `BondeButton`, which scales it with the
          // platform font; only the weight belongs here.
          textStyle: const TextStyle(
            fontFamily: 'Geist',
            fontFamilyFallback: ['Inter'],
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: Brand.onSurface,
          side: const BorderSide(color: Brand.outline),
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Brand.fieldFill,
        isDense: true,
        hintStyle: TextStyle(
          color: Brand.fieldHint,
          fontSize: BondeMetrics.compactFontSize(16),
        ),
        prefixIconColor: Brand.fieldIcon,
        suffixIconColor: Brand.fieldIcon,
        prefixIconConstraints: const BoxConstraints(
          minWidth: 48,
          minHeight: kMinInteractiveDimension,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: const BorderSide(color: Brand.fieldBorder, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: const BorderSide(color: Brand.fieldBorder, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: const BorderSide(color: Brand.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: const BorderSide(color: Brand.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: const BorderSide(color: Brand.error, width: 1.5),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: Brand.outline,
        thickness: 0.5,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Brand.surfaceContainerHigh,
        contentTextStyle: const TextStyle(color: Brand.onSurface),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Brand.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Brand.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: Brand.primary,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Brand.primary;
          }
          return Brand.onSurfaceVariant;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Brand.primary.withValues(alpha: 0.4);
          }
          return Brand.outline;
        }),
      ),
      splashFactory: InkSparkle.splashFactory,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}

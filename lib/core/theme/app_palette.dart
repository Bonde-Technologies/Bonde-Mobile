import 'package:flutter/material.dart';

/// AppColors — semantic color tokens exposed via [ThemeExtension].
///
/// Dark-only design system. Base colors come from the Material ColorScheme
/// (seeded by brand primary `#FF4B00`); semantic tokens below cover the
/// fintech-specific needs: success/error/warning/info + brand accents.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.brand,
    required this.brandContainer,
    required this.brandOnContainer,
    required this.accent,
    required this.success,
    required this.successContainer,
    required this.error,
    required this.errorContainer,
    required this.warning,
    required this.warningContainer,
    required this.info,
    required this.infoContainer,
    required this.surfaceRaised,
    required this.surfacePopup,
    required this.border,
    required this.scrim,
  });

  /// Brand orange — primary actions, active states, highlights.
  final Color brand;

  /// Tinted orange surface (chips, selected backgrounds).
  final Color brandContainer;

  /// Text/icons on [brandContainer].
  final Color brandOnContainer;

  /// Supporting orange for gradients / accents.
  final Color accent;

  /// Positive balances, success toasts.
  final Color success;

  final Color successContainer;

  /// Negative balances, failure toasts, destructive actions.
  final Color error;

  final Color errorContainer;

  /// Warnings.
  final Color warning;

  final Color warningContainer;

  /// Informational toasts, links.
  final Color info;

  final Color infoContainer;

  /// Elevated surface (app bars, cards).
  final Color surfaceRaised;

  /// Popups, dialogs, sheets.
  final Color surfacePopup;

  /// Dividers, input borders.
  final Color border;

  /// Modal scrim.
  final Color scrim;

  @override
  AppColors copyWith({
    Color? brand,
    Color? brandContainer,
    Color? brandOnContainer,
    Color? accent,
    Color? success,
    Color? successContainer,
    Color? error,
    Color? errorContainer,
    Color? warning,
    Color? warningContainer,
    Color? info,
    Color? infoContainer,
    Color? surfaceRaised,
    Color? surfacePopup,
    Color? border,
    Color? scrim,
  }) => AppColors(
    brand: brand ?? this.brand,
    brandContainer: brandContainer ?? this.brandContainer,
    brandOnContainer: brandOnContainer ?? this.brandOnContainer,
    accent: accent ?? this.accent,
    success: success ?? this.success,
    successContainer: successContainer ?? this.successContainer,
    error: error ?? this.error,
    errorContainer: errorContainer ?? this.errorContainer,
    warning: warning ?? this.warning,
    warningContainer: warningContainer ?? this.warningContainer,
    info: info ?? this.info,
    infoContainer: infoContainer ?? this.infoContainer,
    surfaceRaised: surfaceRaised ?? this.surfaceRaised,
    surfacePopup: surfacePopup ?? this.surfacePopup,
    border: border ?? this.border,
    scrim: scrim ?? this.scrim,
  );

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    return AppColors(
      brand: Color.lerp(brand, other.brand, t)!,
      brandContainer: Color.lerp(brandContainer, other.brandContainer, t)!,
      brandOnContainer: Color.lerp(
        brandOnContainer,
        other.brandOnContainer,
        t,
      )!,
      accent: Color.lerp(accent, other.accent, t)!,
      success: Color.lerp(success, other.success, t)!,
      successContainer: Color.lerp(
        successContainer,
        other.successContainer,
        t,
      )!,
      error: Color.lerp(error, other.error, t)!,
      errorContainer: Color.lerp(errorContainer, other.errorContainer, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningContainer: Color.lerp(
        warningContainer,
        other.warningContainer,
        t,
      )!,
      info: Color.lerp(info, other.info, t)!,
      infoContainer: Color.lerp(infoContainer, other.infoContainer, t)!,
      surfaceRaised: Color.lerp(surfaceRaised, other.surfaceRaised, t)!,
      surfacePopup: Color.lerp(surfacePopup, other.surfacePopup, t)!,
      border: Color.lerp(border, other.border, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
    );
  }
}

// ---------------------------------------------------------------------------
// Static palette (brand tokens) — reference values from the design system.
// ---------------------------------------------------------------------------
abstract final class Brand {
  static const Color primary = Color(0xFFFF4B00);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color primaryContainer = Color(0xFF3A1A05);
  static const Color onPrimaryContainer = Color(0xFFFFD8C7);

  /// Darker shade of [primary] used for disabled primary buttons/actions.
  static const Color primaryDarker = Color(0xFFB23400);
  static const Color secondary = Color(0xFFFF7A45);

  static const Color background = Color(0xFF141313);
  static const Color splashBackground = Color(0xFF23030A);
  static const Color splashMuted = Color(0xFFC3A3AA);
  static const Color surface = Color(0xFF121212);
  static const Color surfaceContainer = Color(0xFF1E1E1E);
  static const Color surfaceContainerHigh = Color(0xFF2A2A2A);
  static const Color onSurface = Color(0xFFF5F5F5);
  static const Color onSurfaceVariant = Color(0xFFA8A8A8);
  static const Color outline = Color(0xFF3A3A3A);

  static const Color success = Color(0xFF34C77B);
  static const Color error = Color(0xFFFF5252);
  static const Color warning = Color(0xFFFFB74D);
  static const Color info = Color(0xFF4FC3F7);

  // --- Input field tokens ---------------------------------------------------
  /// Translucent white fill for input fields/containers.
  static const Color fieldFill = Color(0x0EFFFFFF);

  /// Subtle border around input fields/containers.
  static const Color fieldBorder = Color(0x12FFFFFF);

  /// Placeholder text inside input fields.
  static const Color fieldHint = Color(0xFFB0B0B0);

  /// Leading/trailing icons inside input fields.
  static const Color fieldIcon = Color(0xFFCCCCCC);

  // --- Destructive action tokens --------------------------------------------
  /// Translucent red fill for destructive/tinted buttons.
  static const Color rejectFill = Color(0x1FBC1111);

  /// Subtle red border for destructive buttons.
  static const Color rejectBorder = Color(0x66BC1111);

  // --- In-app notification banner tokens --------------------------------------
  /// Translucent card fill of the system-style notification banner.
  static const Color bannerSurface = Color(0xDE212328);

  // --- Approval tone banners (renewal / security-review) ----------------------
  /// Deep orange fill of the renewal + AI-recommendation banners.
  static const Color bannerOrangeFill = Color(0xFF2B1C1A);

  /// Rust border around the orange tone banners.
  static const Color bannerOrangeBorder = Color(0xFF4A2A24);

  /// Dark amber fill of the security-review banner and risk-factor header.
  static const Color bannerYellowFill = Color(0xFF262319);

  /// Olive border around the security tone banners.
  static const Color bannerYellowBorder = Color(0xFF4A4020);

  /// Luminous yellow used for security-review icons and headings.
  static const Color bannerYellowIcon = Color(0xFFFFD60A);

  // --- Filter / selection tokens ---------------------------------------------
  /// Fill for unselected filter pills.
  static const Color pillInactive = Color(0xFF232225);

  // --- Chat input tokens ------------------------------------------------------
  /// Pill background of the chat input box.
  static const Color chatInputFill = Color(0xFF212024);

  /// Circular action button fill inside the chat input (e.g. add/plus).
  static const Color chatActionFill = Color(0xFF2D2C31);

  /// Placeholder text inside the chat input.
  static const Color chatHint = Color(0xFF9E9E9E);

  // --- Insight / talk overlay tokens ------------------------------------------
  /// Fill of the insight callout card.
  static const Color insightFill = Color(0xFF1B120E);

  /// Fill of the 'Talk to Bonde' card.
  static const Color talkCardFill = Color(0xFF1E1E22);

  /// Body text inside the insight card.
  static const Color insightBodyText = Color(0xFFD0D0D0);

  // --- Calendar picker tokens --------------------------------------------------
  /// Dialog surface of the calendar picker.
  static const Color calendarSurface = Color(0xFF161618);

  /// Base cell fill for days, months and years.
  static const Color calendarCell = Color(0xFF222226);

  /// Muted cell fill (weekday headers, Cancel button).
  static const Color calendarCellMuted = Color(0xFF26262B);

  /// Fill of the selected day cell.
  static const Color calendarSelected = Color(0xFF421E0F);

  // --- Time picker tokens ------------------------------------------------------
  /// Muted fill of the Cancel button.
  static const Color timeCancelFill = Color(0xFF242428);

  /// Border of the wheel selection frame (15% white).
  static const Color timeFrameBorder = Color(0x26FFFFFF);

  // --- Virtual card tokens ------------------------------------------------------
  /// Indigo virtual card fill.
  static const Color cardIndigo = Color(0xFF6155F5);

  /// Green virtual card fill.
  static const Color cardGreen = Color(0xFF34C759);

  /// Tan virtual card fill.
  static const Color cardTan = Color(0xFFAC7F5E);

  /// Red virtual card fill.
  static const Color cardRed = Color(0xFFFF383C);

  /// Cyan virtual card fill.
  static const Color cardCyan = Color(0xFF00C3D0);

  /// Randomized card fill pool used when a color isn't supplied.
  static const List<Color> virtualCardColors = <Color>[
    cardIndigo,
    cardGreen,
    cardTan,
    cardRed,
    cardCyan,
  ];

  // Agent-card detail colors, one identity per rule type.
  static const Color agentCardSelfDestruct = Color(0xFF7C5CDB);
  static const Color agentCardMerchant = Color(0xFFB57C50);
  static const Color agentCardTime = Color(0xFF2E8B57);
  static const Color agentCardCategory = Color(0xFF1E90FF);
  static const Color agentCardBudget = Color(0xFF008B8B);
  static const Color agentCardStandard = Color(0xFFE53935);
}

/// Convenience: read AppColors from any BuildContext.
extension AppColorsX on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}

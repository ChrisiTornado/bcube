import 'package:material_ui/material_ui.dart';

/// Design tokens from the iOS `BcubeTheme.swift`, so both apps and the web share one look:
/// dark gradient, orange accent, glassy panels with a thin orange stroke.
abstract final class BcubeColors {
  static const accent = Color(0xFFFFA722);
  static const accentSoft = Color(0xFFFFB53F);
  static const backgroundTop = Color(0xFF111111);
  static const backgroundMiddle = Color(0xFF1A1A1A);
  static const backgroundBottom = Color(0xFF050505);
  static const panel = Color(0x12FFFFFF); // white 7 %
  static const panelStrong = Color(0xD1000000); // black 82 %
  static const panelStroke = Color(0x38FFA722); // accent 22 %
  static const fieldFill = Color(0x12FFFFFF);
  static const fieldStroke = Color(0x14FFFFFF);
  static const textPrimary = Colors.white;
  static const textSecondary = Color(0xB8FFFFFF); // white 72 %
  // Lighter than the iOS app's E64D4D: red text needs 4.5:1 on the dark panels (WCAG AA).
  static const danger = Color(0xFFFF6B6B);
  static const success = Color(0xFF34C759);
  static const warning = Color(0xFFFFD60A);
}

abstract final class BcubeSpacing {
  static const xs = 8.0;
  static const sm = 12.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
}

abstract final class BcubeRadius {
  static const md = 18.0;
  static const lg = 24.0;
  static const xl = 30.0;
}

/// Recurring text styles. Use these instead of inline TextStyles so screens stay consistent.
abstract final class BcubeTextStyles {
  /// Screen and section titles (headers, card titles).
  static const title = TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: BcubeColors.textPrimary);

  /// Big title on auth screens.
  static const display = TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: BcubeColors.textPrimary);

  /// Emphasised line inside a card (e.g. a name).
  static const headline = TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: BcubeColors.textPrimary);

  static const body = TextStyle(fontSize: 15, color: BcubeColors.textPrimary);

  static const bodySecondary = TextStyle(fontSize: 15, color: BcubeColors.textSecondary);

  /// Small bold helper text (loading messages, pagination).
  static const caption = TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: BcubeColors.textSecondary);

  /// Uppercase accent label above a section.
  static const eyebrow = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w800,
    letterSpacing: 1.1,
    color: BcubeColors.accent,
  );

  /// Inline error under a form.
  static const error = TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: BcubeColors.danger);
}

ThemeData buildBcubeTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: BcubeColors.accent, brightness: Brightness.dark).copyWith(
    primary: BcubeColors.accent,
    onPrimary: Colors.black,
    secondary: BcubeColors.accentSoft,
    error: BcubeColors.danger,
    surface: BcubeColors.backgroundTop,
    onSurface: BcubeColors.textPrimary,
  );

  final fieldBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(BcubeRadius.md),
    borderSide: const BorderSide(color: BcubeColors.fieldStroke),
  );

  final base = ThemeData(useMaterial3: true, colorScheme: scheme, brightness: Brightness.dark);

  return base.copyWith(
    // Screens paint BcubeBackground themselves.
    scaffoldBackgroundColor: Colors.transparent,
    textTheme: base.textTheme.apply(bodyColor: BcubeColors.textPrimary, displayColor: BcubeColors.textPrimary),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: BcubeColors.fieldFill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: fieldBorder,
      enabledBorder: fieldBorder,
      focusedBorder: fieldBorder.copyWith(borderSide: const BorderSide(color: BcubeColors.accent, width: 1.4)),
      errorBorder: fieldBorder.copyWith(borderSide: const BorderSide(color: BcubeColors.danger)),
      focusedErrorBorder: fieldBorder.copyWith(borderSide: const BorderSide(color: BcubeColors.danger, width: 1.4)),
      labelStyle: const TextStyle(color: BcubeColors.textSecondary),
      hintStyle: const TextStyle(color: BcubeColors.textSecondary),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: BcubeColors.panelStrong,
      indicatorColor: BcubeColors.accent.withValues(alpha: 0.18),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? BcubeColors.accent : BcubeColors.textSecondary,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        // 11 pt with tighter spacing: five tabs leave ~75 pt each on a 375 pt phone, and
        // "Einstellungen" must stay on one line (checked on devices by integration_test/auth_flow_test.dart).
        (states) => TextStyle(
          fontSize: 11,
          letterSpacing: -0.2,
          fontWeight: FontWeight.w600,
          color: states.contains(WidgetState.selected) ? BcubeColors.accent : BcubeColors.textSecondary,
        ),
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: BcubeColors.accent),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: BcubeColors.panelStrong,
      contentTextStyle: const TextStyle(color: BcubeColors.textPrimary),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BcubeRadius.md),
        side: const BorderSide(color: BcubeColors.panelStroke),
      ),
    ),
  );
}

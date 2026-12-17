import 'package:flutter/material.dart';

/// Core brand colors extracted directly from the ACinema clapperboard logo.
class ACinemaColors {
  static const Color primary = Color(0xFF6F70B4);
  static const Color primaryLight = Color(0xFF9394C7);
  static const Color primaryDark = Color(0xFF55569A);
  static const Color primarySoftTint = Color(0xFFDBDBEC);
  static const Color kidsAccent = Color(0xFF22C55E);

  // Dark defaults (kept for backwards compatibility where const is convenient)
  static const Color background = Color(0xFF0B0B12);
  static const Color surface = Color(0xFF151522);
  static const Color surfaceElevated = Color(0xFF1E1F31);
  static const Color textPrimary = Color(0xFFF4F4FA);
  static const Color textSecondary = Color(0xFFB3B4CC);
  static const Color textMuted = Color(0xFF7B7C98);
  static const Color focusBorder = Color(0xFFFFFFFF);
  static const Color badgeBg = Color(0xFF2A2B42);
}

/// Adaptive palette supporting both Dark Mode (default) and Light Mode.
class ACinemaPalette extends ThemeExtension<ACinemaPalette> {
  const ACinemaPalette({
    required this.isDark,
    required this.background,
    required this.railBackground,
    required this.surface,
    required this.surfaceElevated,
    required this.primary,
    required this.primaryStrong,
    required this.primarySoft,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.border,
    required this.focusBorder,
    required this.focusGlow,
    required this.badgeBg,
    required this.badgeText,
    required this.secondaryButtonBg,
    required this.secondaryButtonText,
    required this.radialHighlight,
    required this.errorSurface,
  });

  final bool isDark;
  final Color background;
  final Color railBackground;
  final Color surface;
  final Color surfaceElevated;
  final Color primary;
  final Color primaryStrong;
  final Color primarySoft;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color border;
  final Color focusBorder;
  final Color focusGlow;
  final Color badgeBg;
  final Color badgeText;
  final Color secondaryButtonBg;
  final Color secondaryButtonText;
  final Color radialHighlight;
  final Color errorSurface;

  static const ACinemaPalette dark = ACinemaPalette(
    isDark: true,
    background: Color(0xFF0B0B12),
    railBackground: Color(0xFF10101A),
    surface: Color(0xFF151522),
    surfaceElevated: Color(0xFF1E1F31),
    primary: ACinemaColors.primary,
    primaryStrong: Color(0xFF8182C4),
    primarySoft: ACinemaColors.primaryLight,
    textPrimary: Color(0xFFF4F4FA),
    textSecondary: Color(0xFFB3B4CC),
    textMuted: Color(0xFF7B7C98),
    border: Color(0xFF2B2C44),
    focusBorder: Color(0xFFFFFFFF),
    focusGlow: Color(0xFF9394C7),
    badgeBg: Color(0xFF2A2B42),
    badgeText: Color(0xFFF4F4FA),
    secondaryButtonBg: Color(0x2EFFFFFF),
    secondaryButtonText: Color(0xFFFFFFFF),
    radialHighlight: Color(0xFF1F203D),
    errorSurface: Color(0xFF3A1A26),
  );

  static const ACinemaPalette light = ACinemaPalette(
    isDark: false,
    background: Color(0xFFF4F4FA),
    railBackground: Color(0xFFEBEBF6),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFE4E5F3),
    primary: ACinemaColors.primary,
    primaryStrong: ACinemaColors.primaryDark,
    primarySoft: ACinemaColors.primarySoftTint,
    textPrimary: Color(0xFF171728),
    textSecondary: Color(0xFF4F5070),
    textMuted: Color(0xFF787996),
    border: Color(0xFFD2D3E7),
    focusBorder: ACinemaColors.primaryDark,
    focusGlow: ACinemaColors.primary,
    badgeBg: Color(0xFFE2E3F4),
    badgeText: Color(0xFF262742),
    secondaryButtonBg: Color(0xFFE2E3F4),
    secondaryButtonText: Color(0xFF1D1E34),
    radialHighlight: Color(0xFFDFDFF2),
    errorSurface: Color(0xFFFDECEF),
  );

  @override
  ACinemaPalette copyWith({
    bool? isDark,
    Color? background,
    Color? railBackground,
    Color? surface,
    Color? surfaceElevated,
    Color? primary,
    Color? primaryStrong,
    Color? primarySoft,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? border,
    Color? focusBorder,
    Color? focusGlow,
    Color? badgeBg,
    Color? badgeText,
    Color? secondaryButtonBg,
    Color? secondaryButtonText,
    Color? radialHighlight,
    Color? errorSurface,
  }) {
    return ACinemaPalette(
      isDark: isDark ?? this.isDark,
      background: background ?? this.background,
      railBackground: railBackground ?? this.railBackground,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      primary: primary ?? this.primary,
      primaryStrong: primaryStrong ?? this.primaryStrong,
      primarySoft: primarySoft ?? this.primarySoft,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      border: border ?? this.border,
      focusBorder: focusBorder ?? this.focusBorder,
      focusGlow: focusGlow ?? this.focusGlow,
      badgeBg: badgeBg ?? this.badgeBg,
      badgeText: badgeText ?? this.badgeText,
      secondaryButtonBg: secondaryButtonBg ?? this.secondaryButtonBg,
      secondaryButtonText: secondaryButtonText ?? this.secondaryButtonText,
      radialHighlight: radialHighlight ?? this.radialHighlight,
      errorSurface: errorSurface ?? this.errorSurface,
    );
  }

  @override
  ACinemaPalette lerp(ThemeExtension<ACinemaPalette>? other, double t) {
    if (other is! ACinemaPalette) return this;
    return ACinemaPalette(
      isDark: t < 0.5 ? isDark : other.isDark,
      background: Color.lerp(background, other.background, t) ?? background,
      railBackground:
          Color.lerp(railBackground, other.railBackground, t) ?? railBackground,
      surface: Color.lerp(surface, other.surface, t) ?? surface,
      surfaceElevated:
          Color.lerp(surfaceElevated, other.surfaceElevated, t) ??
          surfaceElevated,
      primary: Color.lerp(primary, other.primary, t) ?? primary,
      primaryStrong:
          Color.lerp(primaryStrong, other.primaryStrong, t) ?? primaryStrong,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t) ?? primarySoft,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t) ?? textPrimary,
      textSecondary:
          Color.lerp(textSecondary, other.textSecondary, t) ?? textSecondary,
      textMuted: Color.lerp(textMuted, other.textMuted, t) ?? textMuted,
      border: Color.lerp(border, other.border, t) ?? border,
      focusBorder: Color.lerp(focusBorder, other.focusBorder, t) ?? focusBorder,
      focusGlow: Color.lerp(focusGlow, other.focusGlow, t) ?? focusGlow,
      badgeBg: Color.lerp(badgeBg, other.badgeBg, t) ?? badgeBg,
      badgeText: Color.lerp(badgeText, other.badgeText, t) ?? badgeText,
      secondaryButtonBg:
          Color.lerp(secondaryButtonBg, other.secondaryButtonBg, t) ??
          secondaryButtonBg,
      secondaryButtonText:
          Color.lerp(secondaryButtonText, other.secondaryButtonText, t) ??
          secondaryButtonText,
      radialHighlight:
          Color.lerp(radialHighlight, other.radialHighlight, t) ??
          radialHighlight,
      errorSurface:
          Color.lerp(errorSurface, other.errorSurface, t) ?? errorSurface,
    );
  }
}

extension ACinemaPaletteContext on BuildContext {
  ACinemaPalette get acinemaColors {
    return Theme.of(this).extension<ACinemaPalette>() ?? ACinemaPalette.dark;
  }
}

class ACinemaTheme {
  static ThemeData darkTheme() => _buildTheme(ACinemaPalette.dark);

  static ThemeData lightTheme() => _buildTheme(ACinemaPalette.light);

  static ThemeData _buildTheme(ACinemaPalette palette) {
    final base = palette.isDark
        ? ThemeData.dark(useMaterial3: true)
        : ThemeData.light(useMaterial3: true);

    return base.copyWith(
      scaffoldBackgroundColor: palette.background,
      colorScheme: palette.isDark
          ? ColorScheme.dark(
              primary: palette.primary,
              onPrimary: Colors.white,
              secondary: palette.primarySoft,
              surface: palette.surface,
              onSurface: palette.textPrimary,
            )
          : ColorScheme.light(
              primary: palette.primaryStrong,
              onPrimary: Colors.white,
              secondary: palette.primary,
              surface: palette.surface,
              onSurface: palette.textPrimary,
            ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: palette.textPrimary,
      ),
      textTheme: base.textTheme.apply(
        bodyColor: palette.textPrimary,
        displayColor: palette.textPrimary,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.surfaceElevated,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: palette.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: palette.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: palette.primary, width: 2),
        ),
        hintStyle: TextStyle(color: palette.textMuted),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: palette.surfaceElevated,
        contentTextStyle: TextStyle(color: palette.textPrimary, fontSize: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        behavior: SnackBarBehavior.floating,
      ),
      extensions: [palette],
    );
  }
}

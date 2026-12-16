import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:waiter_pos/theme/tokens.dart';

@immutable
class WpColors extends ThemeExtension<WpColors> {
  const WpColors({
    required this.surface,
    required this.surfaceRaised,
    required this.surfaceOverlay,
    required this.border,
    required this.borderStrong,
    required this.textPrimary,
    required this.textMuted,
    required this.textInverse,
    required this.primary,
    required this.primaryHover,
    required this.primaryPressed,
    required this.primaryForeground,
    required this.success,
    required this.warning,
    required this.danger,
    required this.info,
    required this.surfaceTheme,
  });

  factory WpColors.venue() => const WpColors(
    surface: WpTokens.darkSurface,
    surfaceRaised: WpTokens.darkSurfaceRaised,
    surfaceOverlay: WpTokens.darkSurfaceOverlay,
    border: WpTokens.darkBorder,
    borderStrong: WpTokens.darkBorderStrong,
    textPrimary: WpTokens.darkTextPrimary,
    textMuted: WpTokens.darkTextMuted,
    textInverse: WpTokens.darkTextInverse,
    primary: WpTokens.brandPrimary,
    primaryHover: WpTokens.brandPrimaryHover,
    primaryPressed: WpTokens.brandPrimaryPressed,
    primaryForeground: WpTokens.brandPrimaryForeground,
    success: WpTokens.success,
    warning: WpTokens.warning,
    danger: WpTokens.danger,
    info: WpTokens.info,
    surfaceTheme: SurfaceTheme.venue,
  );

  factory WpColors.office() => const WpColors(
    surface: WpTokens.lightSurface,
    surfaceRaised: WpTokens.lightSurfaceRaised,
    surfaceOverlay: WpTokens.lightSurfaceOverlay,
    border: WpTokens.lightBorder,
    borderStrong: WpTokens.lightBorderStrong,
    textPrimary: WpTokens.lightTextPrimary,
    textMuted: WpTokens.lightTextMuted,
    textInverse: WpTokens.lightTextInverse,
    primary: WpTokens.brandPrimary,
    primaryHover: WpTokens.brandPrimaryHover,
    primaryPressed: WpTokens.brandPrimaryPressed,
    primaryForeground: WpTokens.brandPrimaryForeground,
    success: WpTokens.success,
    warning: WpTokens.warning,
    danger: WpTokens.danger,
    info: WpTokens.info,
    surfaceTheme: SurfaceTheme.office,
  );

  final Color surface;
  final Color surfaceRaised;
  final Color surfaceOverlay;
  final Color border;
  final Color borderStrong;
  final Color textPrimary;
  final Color textMuted;
  final Color textInverse;
  final Color primary;
  final Color primaryHover;
  final Color primaryPressed;
  final Color primaryForeground;
  final Color success;
  final Color warning;
  final Color danger;
  final Color info;
  final SurfaceTheme surfaceTheme;

  static WpColors of(BuildContext context) {
    return Theme.of(context).extension<WpColors>()!;
  }

  @override
  WpColors copyWith({
    Color? surface,
    Color? surfaceRaised,
    Color? surfaceOverlay,
    Color? border,
    Color? borderStrong,
    Color? textPrimary,
    Color? textMuted,
    Color? textInverse,
    Color? primary,
    Color? primaryHover,
    Color? primaryPressed,
    Color? primaryForeground,
    Color? success,
    Color? warning,
    Color? danger,
    Color? info,
    SurfaceTheme? surfaceTheme,
  }) {
    return WpColors(
      surface: surface ?? this.surface,
      surfaceRaised: surfaceRaised ?? this.surfaceRaised,
      surfaceOverlay: surfaceOverlay ?? this.surfaceOverlay,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      textPrimary: textPrimary ?? this.textPrimary,
      textMuted: textMuted ?? this.textMuted,
      textInverse: textInverse ?? this.textInverse,
      primary: primary ?? this.primary,
      primaryHover: primaryHover ?? this.primaryHover,
      primaryPressed: primaryPressed ?? this.primaryPressed,
      primaryForeground: primaryForeground ?? this.primaryForeground,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      info: info ?? this.info,
      surfaceTheme: surfaceTheme ?? this.surfaceTheme,
    );
  }

  @override
  WpColors lerp(ThemeExtension<WpColors>? other, double t) {
    if (other is! WpColors) return this;
    return t < 0.5 ? this : other;
  }
}

abstract final class WaiterTheme {
  static ThemeData from(SurfaceTheme surface) {
    final colors = surface == SurfaceTheme.venue
        ? WpColors.venue()
        : WpColors.office();
    final brightness = surface == SurfaceTheme.venue
        ? Brightness.dark
        : Brightness.light;

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: colors.surface,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: colors.primary,
        onPrimary: colors.primaryForeground,
        secondary: colors.info,
        onSecondary: colors.textPrimary,
        error: colors.danger,
        onError: colors.textPrimary,
        surface: colors.surface,
        onSurface: colors.textPrimary,
      ),
    );

    final textTheme = GoogleFonts.interTextTheme(
      base.textTheme,
    ).apply(bodyColor: colors.textPrimary, displayColor: colors.textPrimary);

    return base.copyWith(
      textTheme: textTheme,
      extensions: <ThemeExtension<dynamic>>[colors],
      appBarTheme: AppBarTheme(
        backgroundColor: colors.surfaceRaised,
        foregroundColor: colors.textPrimary,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
      ),
      dividerColor: colors.border,
      splashFactory: InkRipple.splashFactory,
      tooltipTheme: TooltipThemeData(
        waitDuration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: colors.surfaceOverlay,
          borderRadius: BorderRadius.circular(WpTokens.radiusSm),
          border: Border.all(color: colors.border),
        ),
        textStyle: textTheme.bodySmall?.copyWith(color: colors.textPrimary),
      ),
    );
  }
}

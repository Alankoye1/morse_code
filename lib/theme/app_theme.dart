import 'package:flutter/material.dart';

/// Colours borrowed from maritime signalling: harbour blue, a signal lamp, and
/// the white paper tape of a telegraph register.
abstract final class AppColors {
  static const harbour = Color(0xFF1B2F78);
  static const abyss = Color(0xFF111F55);
  static const raised = Color(0xFF28428F);
  static const lamp = Color(0xFFFFC531);
  static const lampShade = Color(0xFFC98F00);
  static const flare = Color(0xFFFF7A68);
  static const kelp = Color(0xFF45D6A0);
  static const paper = Color(0xFFF6F8FF);
  static const paperShade = Color(0xFFB4C0E4);
  static const ink = Color(0xFF0C1533);
  static const mist = Color(0xFFBCC8F2);
}

abstract final class AppType {
  static const displayFamily = 'Bricolage';
  static const bodyFamily = 'Atkinson';

  /// Headlines and big letters. The font is variable, so weight is set through
  /// its `wght` axis.
  static TextStyle display(
    double size, {
    double weight = 800,
    Color color = AppColors.paper,
  }) {
    return TextStyle(
      fontFamily: displayFamily,
      fontSize: size,
      height: 1.05,
      color: color,
      fontWeight: FontWeight.w400,
      fontVariations: [
        FontVariation('wght', weight),
        FontVariation('opsz', size.clamp(12, 96)),
      ],
    );
  }
}

ThemeData buildAppTheme() {
  const scheme = ColorScheme.dark(
    primary: AppColors.lamp,
    onPrimary: AppColors.ink,
    secondary: AppColors.kelp,
    onSecondary: AppColors.ink,
    error: AppColors.flare,
    onError: AppColors.ink,
    surface: AppColors.harbour,
    onSurface: AppColors.paper,
    onSurfaceVariant: AppColors.mist,
    surfaceContainerHighest: AppColors.raised,
    outline: AppColors.mist,
    outlineVariant: AppColors.raised,
  );

  final base = ThemeData(
    colorScheme: scheme,
    fontFamily: AppType.bodyFamily,
    scaffoldBackgroundColor: AppColors.harbour,
  );

  return base.copyWith(
    textTheme: base.textTheme.copyWith(
      headlineMedium: AppType.display(30),
      titleLarge: AppType.display(22, weight: 700),
      titleMedium: const TextStyle(
        fontFamily: AppType.bodyFamily,
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: AppColors.paper,
      ),
      bodyLarge: const TextStyle(
        fontFamily: AppType.bodyFamily,
        fontSize: 17,
        height: 1.45,
        color: AppColors.paper,
      ),
      bodyMedium: const TextStyle(
        fontFamily: AppType.bodyFamily,
        fontSize: 15,
        height: 1.4,
        color: AppColors.mist,
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.harbour,
      surfaceTintColor: Colors.transparent,
      foregroundColor: AppColors.paper,
      titleTextStyle: AppType.display(22, weight: 700),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.abyss,
      indicatorColor: AppColors.lamp,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? AppColors.ink
              : AppColors.mist,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: AppType.bodyFamily,
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: states.contains(WidgetState.selected)
              ? AppColors.paper
              : AppColors.mist,
        ),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: AppColors.lamp,
        selectedForegroundColor: AppColors.ink,
        foregroundColor: AppColors.paper,
      ),
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: AppColors.lamp,
      inactiveTrackColor: AppColors.raised,
      thumbColor: AppColors.lamp,
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.paper,
      contentTextStyle: TextStyle(
        fontFamily: AppType.bodyFamily,
        fontSize: 15,
        color: AppColors.ink,
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.abyss,
      titleTextStyle: AppType.display(22, weight: 700),
    ),
  );
}

import 'package:flutter/material.dart';

class StickColors {
  static const bg = Color(0xFF0B0B12);
  static const lime = Color(0xFFC6FF3D);
  static const muted = Color(0xFF6B6B78);
  static const missed = Color(0xFF2C2C3A);

  /// A tiny (rescue) check-in in the history grid: dim lime.
  static const tiny = Color(0xFF6F8F22);

  /// History squares before the habit started, and after today.
  static const notStarted = Color(0xFF1D1D28);
  static const future = Color(0xFF13131B);

  /// Cards behind the history grid and its stats.
  static const card = Color(0xFF16161F);

  /// An unselected chip's outline and label.
  static const chipLine = Color(0xFF3A3A48);
  static const chipText = Color(0xFFCFCFDA);
}

ThemeData stickTheme() {
  const scheme = ColorScheme.dark(
    primary: StickColors.lime,
    onPrimary: StickColors.bg,
    surface: StickColors.bg,
    onSurface: Colors.white,
  );
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: StickColors.bg,
    fontFamily: 'Inter',
  );
  const heading = TextStyle(fontFamily: 'ArchivoBlack');
  // The Inter TTF is one variable font: weight only switches through the
  // `wght` axis, so every style carries it next to fontWeight.
  final t = _withWeightAxis(base.textTheme);
  return base.copyWith(
    // Stick's lime for every selected chip, never Material's teal default.
    chipTheme: ChipThemeData(
      selectedColor: StickColors.lime,
      checkmarkColor: StickColors.bg,
      showCheckmark: false,
      side: WidgetStateBorderSide.resolveWith(
        (s) => BorderSide(
          color: s.contains(WidgetState.selected)
              ? StickColors.lime
              : StickColors.chipLine,
        ),
      ),
      labelStyle: t.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
        fontVariations: const [FontVariation('wght', 600)],
        color: WidgetStateColor.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? StickColors.bg
              : StickColors.chipText,
        ),
      ),
    ),
    textTheme: t.copyWith(
      displayLarge: t.displayLarge?.merge(heading),
      displayMedium: t.displayMedium?.merge(heading),
      displaySmall: t.displaySmall?.merge(heading),
      headlineLarge: t.headlineLarge?.merge(heading),
      headlineMedium: t.headlineMedium?.merge(heading),
      headlineSmall: t.headlineSmall?.merge(heading),
      titleLarge: t.titleLarge?.merge(heading),
    ),
  );
}

TextStyle? _axis(TextStyle? s) {
  if (s == null) return null;
  final w = s.fontWeight ?? FontWeight.w400;
  return s.copyWith(
    fontVariations: [FontVariation('wght', w.value.toDouble())],
  );
}

TextTheme _withWeightAxis(TextTheme t) => t.copyWith(
  displayLarge: _axis(t.displayLarge),
  displayMedium: _axis(t.displayMedium),
  displaySmall: _axis(t.displaySmall),
  headlineLarge: _axis(t.headlineLarge),
  headlineMedium: _axis(t.headlineMedium),
  headlineSmall: _axis(t.headlineSmall),
  titleLarge: _axis(t.titleLarge),
  titleMedium: _axis(t.titleMedium),
  titleSmall: _axis(t.titleSmall),
  bodyLarge: _axis(t.bodyLarge),
  bodyMedium: _axis(t.bodyMedium),
  bodySmall: _axis(t.bodySmall),
  labelLarge: _axis(t.labelLarge),
  labelMedium: _axis(t.labelMedium),
  labelSmall: _axis(t.labelSmall),
);

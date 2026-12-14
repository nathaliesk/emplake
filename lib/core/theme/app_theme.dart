import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../settings/settings_controller.dart';

/// Monta o ThemeData a partir das configurações do jogador.
/// Aplica a fonte escolhida a um TextTheme.
TextTheme fontTextTheme(String family, TextTheme base) {
  if (family == 'Helvetica') {
    return base.apply(fontFamily: 'Helvetica', fontFamilyFallback: const ['Arial', 'sans-serif']);
  }
  try {
    return GoogleFonts.getTextTheme(family, base);
  } catch (_) {
    return base;
  }
}

/// Estilo de amostra de uma fonte (usado no seletor das configurações).
TextStyle fontSample(String family) {
  if (family == 'Helvetica') {
    return const TextStyle(fontFamily: 'Helvetica', fontFamilyFallback: ['Arial', 'sans-serif']);
  }
  try {
    return GoogleFonts.getFont(family);
  } catch (_) {
    return const TextStyle();
  }
}

class AppTheme {
  const AppTheme._();

  static ThemeData build(AppSettings s, Brightness brightness) {
    final scheme = ColorScheme.fromSeed(seedColor: s.seedColor, brightness: brightness);
    final base = ThemeData(colorScheme: scheme, useMaterial3: true, brightness: brightness);
    final text = fontTextTheme(s.fontFamily, base.textTheme);
    return base.copyWith(
      textTheme: text,
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(visualDensity: VisualDensity.compact, textStyle: WidgetStatePropertyAll(text.labelLarge)),
      ),
    );
  }
}

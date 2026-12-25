import 'package:material_ui/material_ui.dart';

/// Colores del amanecer de la pantalla Hoy.
class SunriseColors extends ThemeExtension<SunriseColors> {
  const SunriseColors({
    required this.sky,
    required this.sun,
    required this.farMountain,
    required this.nearMountain,
  });

  final Color sky;
  final Color sun;
  final Color farMountain;
  final Color nearMountain;

  @override
  SunriseColors copyWith() => this;

  @override
  SunriseColors lerp(SunriseColors? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

abstract final class AppTheme {
  static final light = _build(
    const ColorScheme.light(
      surface: Color(0xFFFFFFFF),
      onSurface: Color(0xFF3A1440),
      onSurfaceVariant: Color(0xFF75557A),
      outline: Color(0xFF75557A),
      primary: Color(0xFFB8234A),
      onPrimary: Color(0xFFFFFFFF),
      secondary: Color(0xFFB8234A),
      onSecondary: Color(0xFFFFFFFF),
      // Botones elegidos: días y momento.
      secondaryContainer: Color(0xFFB8234A),
      onSecondaryContainer: Color(0xFFFFFFFF),
    ),
    const SunriseColors(
      sky: Color(0xFFFFC83D),
      sun: Color(0xFFFFFFFF),
      farMountain: Color(0xFFF58A4B),
      nearMountain: Color(0xFFD93A5E),
    ),
  );

  // Sobre la acción oscura el texto blanco no alcanza el contraste AA (S-25).
  static final dark = _build(
    const ColorScheme.dark(
      surface: Color(0xFF2A1230),
      onSurface: Color(0xFFFFEEDD),
      onSurfaceVariant: Color(0xFFD3B3CF),
      outline: Color(0xFFD3B3CF),
      primary: Color(0xFFFF8FA6),
      onPrimary: Color(0xFF2A1230),
      secondary: Color(0xFFFF8FA6),
      onSecondary: Color(0xFF2A1230),
      secondaryContainer: Color(0xFFFF8FA6),
      onSecondaryContainer: Color(0xFF2A1230),
    ),
    const SunriseColors(
      sky: Color(0xFF5B2263),
      sun: Color(0xFFFFC83D),
      farMountain: Color(0xFF8F2F68),
      nearMountain: Color(0xFFC4365C),
    ),
  );

  static ThemeData _build(ColorScheme colors, SunriseColors sunrise) {
    final title = _style('Baloo 2', 34, 700, line: 48);
    final goal = _style('Nunito', 19, 600, line: 28);
    final body = _style('Nunito', 17, 400, line: 24);
    final small = _style('Nunito', 13, 400, line: 18);
    return ThemeData(
      colorScheme: colors,
      extensions: [sunrise],
      scaffoldBackgroundColor: colors.surface,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      textTheme: TextTheme(
        displayLarge: title,
        displayMedium: title,
        displaySmall: title,
        headlineLarge: title,
        headlineMedium: title,
        headlineSmall: title,
        titleLarge: title,
        titleMedium: goal,
        titleSmall: goal,
        bodyLarge: body,
        bodyMedium: body,
        bodySmall: small,
        labelLarge: body,
        labelMedium: small,
        labelSmall: small,
      ).apply(bodyColor: colors.onSurface, displayColor: colors.onSurface),
    );
  }

  /// [line] es el alto de línea. Sin fijarlo, cada sistema lo redondea distinto.
  static TextStyle _style(
    String family,
    double size,
    int weight, {
    required double line,
  }) => TextStyle(
    fontFamily: family,
    fontSize: size,
    height: line / size,
    leadingDistribution: TextLeadingDistribution.even,
    fontWeight: FontWeight(weight),
    fontVariations: [FontVariation.weight(weight.toDouble())],
  );
}

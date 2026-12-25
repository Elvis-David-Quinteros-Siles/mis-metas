import 'package:material_ui/material_ui.dart';

abstract final class AppTheme {
  static final light = _build(
    const ColorScheme.light(
      surface: Color(0xFFFFFFFF),
      onSurface: Color(0xFF3A1440),
      onSurfaceVariant: Color(0xFF75557A),
      outline: Color(0xFF75557A),
      primary: Color(0xFFB8234A),
      onPrimary: Color(0xFFFFFFFF),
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
    ),
  );

  static ThemeData _build(ColorScheme colors) {
    final title = _style('Baloo 2', 34, 700);
    final goal = _style('Nunito', 19, 600);
    final body = _style('Nunito', 17, 400);
    final small = _style('Nunito', 13, 400);
    return ThemeData(
      colorScheme: colors,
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

  static TextStyle _style(String family, double size, int weight) => TextStyle(
    fontFamily: family,
    fontSize: size,
    fontWeight: FontWeight(weight),
    fontVariations: [FontVariation.weight(weight.toDouble())],
  );
}

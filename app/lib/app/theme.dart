import 'package:material_ui/material_ui.dart';

/// Colores del amanecer de la pantalla Hoy.
class SunriseColors extends ThemeExtension<SunriseColors> {
  const SunriseColors({
    required this.sky,
    required this.horizon,
    required this.sun,
    required this.farMountain,
    required this.nearMountain,
  });

  final Color sky;

  /// El cielo junto a las montañas.
  final Color horizon;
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
      surface: Color(0xFFFFF9F4),
      surfaceContainerLow: Color(0xFFFFFFFF),
      surfaceContainer: Color(0xFFFFFFFF),
      surfaceContainerHigh: Color(0xFFFFFFFF),
      surfaceContainerHighest: Color(0xFFFFE6EC),
      // Meta cumplida y fondos suaves.
      primaryContainer: Color(0xFFFFE6EC),
      onPrimaryContainer: Color(0xFF3A1440),
      onSurface: Color(0xFF3A1440),
      onSurfaceVariant: Color(0xFF75557A),
      outline: Color(0xFF75557A),
      outlineVariant: Color(0xFFEBDDE4),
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
      horizon: Color(0xFFFFE3A0),
      sun: Color(0xFFFFFFFF),
      farMountain: Color(0xFFF58A4B),
      nearMountain: Color(0xFFD93A5E),
    ),
  );

  // Sobre la acción oscura el texto blanco no alcanza el contraste AA (S-25).
  static final dark = _build(
    const ColorScheme.dark(
      surface: Color(0xFF2A1230),
      error: Color(0xFFFFB4AB),
      onError: Color(0xFF2A1230),
      surfaceContainerLow: Color(0xFF3A1C42),
      surfaceContainer: Color(0xFF3A1C42),
      surfaceContainerHigh: Color(0xFF3A1C42),
      surfaceContainerHighest: Color(0xFF54284F),
      primaryContainer: Color(0xFF54284F),
      onPrimaryContainer: Color(0xFFFFEEDD),
      onSurface: Color(0xFFFFEEDD),
      onSurfaceVariant: Color(0xFFD3B3CF),
      outline: Color(0xFFD3B3CF),
      outlineVariant: Color(0xFF5C3A63),
      primary: Color(0xFFFF8FA6),
      onPrimary: Color(0xFF2A1230),
      secondary: Color(0xFFFF8FA6),
      onSecondary: Color(0xFF2A1230),
      secondaryContainer: Color(0xFFFF8FA6),
      onSecondaryContainer: Color(0xFF2A1230),
    ),
    const SunriseColors(
      sky: Color(0xFF5B2263),
      horizon: Color(0xFF7A2C6B),
      sun: Color(0xFFFFC83D),
      farMountain: Color(0xFF8F2F68),
      nearMountain: Color(0xFFC4365C),
    ),
  );

  static ThemeData _build(ColorScheme colors, SunriseColors sunrise) {
    final title = _style('Baloo 2', 34, 700, line: 48);
    final page = _style('Baloo 2', 24, 700, line: 32);
    final goal = _style('Nunito', 19, 600, line: 28);
    final body = _style('Nunito', 17, 400, line: 24);
    final small = _style('Nunito', 13, 400, line: 18);
    final button = _style('Nunito', 17, 700, line: 24);
    const buttonSize = Size(64, 52);
    const buttonPadding = EdgeInsets.symmetric(horizontal: 24, vertical: 12);
    final hairline = BorderSide(color: colors.outlineVariant);
    final card = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: hairline,
    );
    return ThemeData(
      colorScheme: colors,
      extensions: [sunrise],
      scaffoldBackgroundColor: colors.surface,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      appBarTheme: AppBarTheme(
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 4,
        titleTextStyle: page.copyWith(color: colors.onSurface),
      ),
      cardTheme: CardThemeData(
        color: colors.surfaceContainerLow,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: card,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: buttonSize,
          padding: buttonPadding,
          textStyle: button,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: buttonSize,
          padding: buttonPadding,
          textStyle: button,
          side: BorderSide(color: colors.outline),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          textStyle: button,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        shape: const CircleBorder(),
        sizeConstraints: const BoxConstraints.tightFor(width: 60, height: 60),
        iconSize: 28,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colors.surfaceContainerLow,
        selectedColor: colors.primary,
        checkmarkColor: colors.onPrimary,
        side: WidgetStateBorderSide.resolveWith(
          (states) => BorderSide(
            color: states.contains(WidgetState.selected)
                ? colors.primary
                : colors.outline,
          ),
        ),
        shape: const StadiumBorder(),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: colors.surfaceContainerLow,
        border: UnderlineInputBorder(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          borderSide: BorderSide(color: colors.outline),
        ),
      ),
      dialogTheme: DialogThemeData(
        titleTextStyle: page.copyWith(color: colors.onSurface),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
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

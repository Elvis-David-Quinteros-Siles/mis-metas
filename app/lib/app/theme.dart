import 'package:material_ui/material_ui.dart';

/// Un momento del cielo: de noche a pleno día.
@immutable
class SkyStage {
  const SkyStage(this.sky, this.far, this.near, this.text);

  final Color sky;
  final Color far;
  final Color near;

  /// El color del texto que va sobre [sky].
  final Color text;

  static SkyStage lerp(SkyStage a, SkyStage b, double t) => SkyStage(
    Color.lerp(a.sky, b.sky, t)!,
    Color.lerp(a.far, b.far, t)!,
    Color.lerp(a.near, b.near, t)!,
    Color.lerp(a.text, b.text, t)!,
  );
}

/// Los 6 cielos, según el avance del día (S-47).
class SkyColors extends ThemeExtension<SkyColors> {
  const SkyColors(this.stages, {this.alwaysNight = false});

  final List<SkyStage> stages;
  final bool alwaysNight;

  @override
  SkyColors copyWith() => this;

  @override
  SkyColors lerp(SkyColors? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

/// El color de cada meta, según su orden de creación (S-48).
class GoalColors extends ThemeExtension<GoalColors> {
  const GoalColors(this.accents, {required this.onAccent});

  final List<Color> accents;
  final Color onAccent;

  Color accent(int order) => accents[order % accents.length];

  /// El fondo de una meta cumplida, sobre [card].
  Color tint(Color accent, Color card) =>
      Color.alphaBlend(accent.withValues(alpha: 0.16), card);

  @override
  GoalColors copyWith() => this;

  @override
  GoalColors lerp(GoalColors? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

/// El color de cada área, según su estilo. Siempre va con un ícono (RF-25.3).
class AreaColors extends ThemeExtension<AreaColors> {
  const AreaColors(this.styles, {required this.onArea});

  final List<Color> styles;
  final Color onArea;

  @override
  AreaColors copyWith() => this;

  @override
  AreaColors lerp(AreaColors? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

const _ink = Color(0xFF3A1440);
const _cream = Color(0xFFFFEEDD);
const _orange = Color(0xFFF58A4B);
const _rose = Color(0xFFD93A5E);
const _plum = Color(0xFF8F2F68);
const _wine = Color(0xFFC4365C);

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
    const SkyColors([
      SkyStage(Color(0xFF5B2263), _plum, _wine, Colors.white),
      SkyStage(Color(0xFF8F2F68), Color(0xFFB23C6A), _wine, Colors.white),
      SkyStage(_orange, Color(0xFFD9531E), _rose, _ink),
      SkyStage(Color(0xFFFBA63F), _orange, _rose, _ink),
      SkyStage(Color(0xFFFFB93D), _orange, _rose, _ink),
      SkyStage(Color(0xFFFFC83D), _orange, _rose, _ink),
    ]),
    const GoalColors([
      Color(0xFFD9531E), Color(0xFF93358D), Color(0xFFB86E00), //
      Color(0xFFB8234A), Color(0xFF5B2263), Color(0xFFE2506F),
      Color(0xFF946000), Color(0xFF6B4A2A),
    ], onAccent: Colors.white),
    const AreaColors([
      Color(0xFF3E7A2E), Color(0xFF2B5FA8), Color(0xFF6B4A2A), //
      Color(0xFFB8234A), Color(0xFFA85F00), Color(0xFF93358D),
      Color(0xFF0F766E), Color(0xFF8A6A00), Color(0xFF5B2263),
      Color(0xFFD0441A), Color(0xFF4A5568), Color(0xFFC73A78),
    ], onArea: Colors.white),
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
    const SkyColors([
      SkyStage(Color(0xFF3F1C55), Color(0xFF6E2F76), _plum, _cream),
      SkyStage(Color(0xFF4A1F5C), Color(0xFF7A2C6B), _plum, _cream),
      SkyStage(Color(0xFF5B2263), _plum, _wine, _cream),
      SkyStage(Color(0xFF652667), _plum, _wine, _cream),
      SkyStage(Color(0xFF702969), Color(0xFFA53F72), _wine, _cream),
      SkyStage(Color(0xFF7A2C6B), Color(0xFFA53F72), _wine, _cream),
    ], alwaysNight: true),
    const GoalColors([
      Color(0xFFFF8A5B), Color(0xFFF08BE0), Color(0xFFFFB04A), //
      Color(0xFFFF8FA6), Color(0xFFC9A2FF), Color(0xFFFFB9A8),
      Color(0xFFFFD75E), Color(0xFFF3E9B5),
    ], onAccent: Color(0xFF2A1230)),
    const AreaColors([
      Color(0xFFA5D694), Color(0xFF9CC4FF), Color(0xFFD9B899), //
      Color(0xFFFF8FA6), Color(0xFFFFB04A), Color(0xFFF08BE0),
      Color(0xFF6FD6CB), Color(0xFFFFD75E), Color(0xFFC9A2FF),
      Color(0xFFFF8A5B), Color(0xFFC3CCDA), Color(0xFFFFB3D1),
    ], onArea: Color(0xFF2A1230)),
  );

  static ThemeData _build(
    ColorScheme colors,
    SkyColors sky,
    GoalColors goals,
    AreaColors areas,
  ) {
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
      extensions: [sky, goals, areas],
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
        // El borde la separa de la barra y de cualquier fondo.
        shape: CircleBorder(
          side: BorderSide(color: colors.surfaceContainerLow, width: 5),
        ),
        sizeConstraints: const BoxConstraints.tightFor(width: 68, height: 68),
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
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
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

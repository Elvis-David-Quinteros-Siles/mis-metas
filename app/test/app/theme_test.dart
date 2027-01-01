import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/theme.dart';
import 'package:mismetas/features/goals/domain/area.dart';

double contraste(Color a, Color b) {
  final luces = [a.computeLuminance(), b.computeLuminance()];
  return (luces.reduce(max) + 0.05) / (luces.reduce(min) + 0.05);
}

void main() {
  for (final (nombre, tema) in [
    ('claro', AppTheme.light),
    ('oscuro', AppTheme.dark),
  ]) {
    final c = tema.colorScheme;

    test('rnf03 el tema $nombre cumple el contraste AA', () {
      expect(contraste(c.onSurface, c.surface), greaterThanOrEqualTo(4.5));
      expect(
        contraste(c.onSurfaceVariant, c.surface),
        greaterThanOrEqualTo(4.5),
      );
      expect(contraste(c.outline, c.surface), greaterThanOrEqualTo(3));
      expect(contraste(c.primary, c.surface), greaterThanOrEqualTo(4.5));
      expect(contraste(c.onPrimary, c.primary), greaterThanOrEqualTo(4.5));
      expect(
        contraste(c.onSecondaryContainer, c.secondaryContainer),
        greaterThanOrEqualTo(4.5),
      );
      expect(contraste(c.onError, c.error), greaterThanOrEqualTo(4.5));
      expect(contraste(c.error, c.surface), greaterThanOrEqualTo(4.5));
    });

    test('s47 el texto cumple el contraste en los 6 cielos: $nombre', () {
      final skies = tema.extension<SkyColors>()!.stages;
      expect(skies, hasLength(6));
      for (final sky in skies) {
        expect(contraste(sky.text, sky.sky), greaterThanOrEqualTo(4.5));
      }
      final empty = skies.first;
      expect(contraste(Colors.white, empty.near), greaterThanOrEqualTo(4.5));
    });

    test('s48 los colores de las metas se distinguen: $nombre', () {
      final goals = tema.extension<GoalColors>()!;
      for (final color in goals.accents) {
        expect(
          contraste(color, c.surfaceContainerLow),
          greaterThanOrEqualTo(3),
        );
        expect(contraste(goals.onAccent, color), greaterThanOrEqualTo(3));
        final tint = goals.tint(color, c.surfaceContainerLow);
        expect(contraste(c.onSurfaceVariant, tint), greaterThanOrEqualTo(4.5));
      }
    });

    test('rf25.3 los 12 colores de área se ven en el tema $nombre', () {
      final areas = tema.extension<AreaColors>()!;
      expect(areas.styles, hasLength(Area.styles));
      expect(areas.styles.toSet(), hasLength(Area.styles));
      for (final color in areas.styles) {
        // Ícono sobre el color, y color sobre las tarjetas.
        expect(contraste(areas.onArea, color), greaterThanOrEqualTo(4.5));
        expect(
          contraste(color, c.surfaceContainerLow),
          greaterThanOrEqualTo(3),
        );
      }
    });

    test('rnf03 lo elegido en el tema $nombre usa el color de acción', () {
      expect(c.secondaryContainer, c.primary);
      expect(c.secondary, c.primary);
    });

    test('rnf03 ningún texto del tema $nombre es menor de 13', () {
      final t = tema.textTheme;
      for (final estilo in [
        t.displayLarge, t.displayMedium, t.displaySmall, //
        t.headlineLarge, t.headlineMedium, t.headlineSmall,
        t.titleLarge, t.titleMedium, t.titleSmall,
        t.bodyLarge, t.bodyMedium, t.bodySmall,
        t.labelLarge, t.labelMedium, t.labelSmall,
      ]) {
        expect(estilo!.fontSize, greaterThanOrEqualTo(13));
      }
    });
  }
}

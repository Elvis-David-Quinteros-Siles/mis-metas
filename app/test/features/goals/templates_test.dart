import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations_es.dart';
import 'package:mismetas/features/goals/domain/area.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/goals/presentation/area_templates.dart';

import '../../support/fake_goals_repository.dart';
import '../../support/fake_preferences.dart';
import '../../support/goals.dart';
import '../../support/pump_app.dart';

void main() {
  Future<void> tocar(WidgetTester tester, String texto) async {
    await tester.ensureVisible(find.text(texto).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(texto).last);
    await tester.pumpAndSettle();
  }

  test('rf26.5 todas las plantillas se pueden guardar tal como están', () {
    final grupos = AppLocalizationsEs().areaTemplates(Area.builtIn);
    expect(grupos.map((g) => g.$1), Area.builtIn);
    final plantillas = [for (final (_, lista) in grupos) ...lista];
    expect(plantillas, hasLength(18));
    expect({for (final p in plantillas) p.text}, hasLength(18));
    for (final (area, lista) in grupos) {
      for (final plantilla in lista) {
        expect(plantilla.failure, isNull);
        expect(plantilla.areaId, area.id);
      }
    }
  });

  test('s125 las de un área quitada siguen, sin área', () {
    final grupos = AppLocalizationsEs().areaTemplates(
      Area.builtIn.skip(1).toList(),
    );
    expect(grupos, hasLength(6));
    expect(grupos.first.$2.first.areaId, isNull);
  });

  testWidgets('rf26.5 se parte de una plantilla y se cambia', (tester) async {
    final metas = FakeGoalsRepository();
    await pumpApp(tester, metas);
    await tester.tap(find.byTooltip('Nueva meta'));
    await tester.pumpAndSettle();
    await tocar(tester, 'Partir de una plantilla');
    await tocar(tester, 'Aprender');
    expect(find.text('Caminar 10 minutos'), findsNothing);
    await tocar(tester, 'Leer 5 páginas');
    await tester.enterText(
      find.widgetWithText(TextField, 'Leer 5 páginas'),
      'Leer 10 páginas',
    );
    await tester.pumpAndSettle();
    expect(metas.goals, isEmpty);
    await tocar(tester, 'Guardar');
    final detalles = metas.goals.single.goal.details;
    expect(detalles.text, 'Leer 10 páginas');
    expect(detalles.minimalVersion, 'Leer 1 página');
    expect(detalles.dayPart, DayPart.night);
    expect(detalles.areaId, Area.builtIn[1].id);
  });

  testWidgets('rf26.6 el límite se elige, sugiere y no impide guardar', (
    tester,
  ) async {
    final preferencias = FakePreferences()..limit = 4;
    final metas = FakeGoalsRepository([
      for (var i = 0; i < 2; i++)
        TrackedGoal(goalOf(id: '$i', text: 'Meta $i'), const {}),
    ]);
    await pumpApp(tester, metas, preferences: preferencias);
    await tester.tap(find.byTooltip('Ajustes'));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.byTooltip('Menos metas'));
    expect(find.text('Sugerirlo desde 4 metas al día'), findsOneWidget);
    await tester.tap(find.byTooltip('Menos metas'));
    await tester.pumpAndSettle();
    expect(preferencias.limit, 3);
    // No baja de 3.
    await tester.tap(find.byTooltip('Menos metas'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(preferencias.limit, 3);
    await tester.tap(find.byType(BackButton).last);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Nueva meta'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Ya tienes varias metas'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Otra');
    await tester.pumpAndSettle();
    await tocar(tester, 'Guardar');
    expect(metas.goals, hasLength(3));
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/sol/sol_scene.dart';
import 'package:mismetas/features/settings/domain/theme_choice.dart';
import 'package:mismetas/features/today/presentation/today_page.dart';

import '../../support/fake_goals_repository.dart';
import '../../support/fake_local_data.dart';
import '../../support/fake_preferences.dart';
import '../../support/pump_app.dart';

void main() {
  Brightness brillo(WidgetTester tester) =>
      Theme.of(tester.element(find.byType(Scaffold).last)).brightness;

  testWidgets('rf13.1 elige el tema y lo guarda en el teléfono', (
    tester,
  ) async {
    final preferencias = FakePreferences();
    await pumpApp(tester, FakeGoalsRepository(), preferences: preferencias);
    await tester.tap(find.byTooltip('Ajustes'));
    await tester.pumpAndSettle();
    expect(brillo(tester), Brightness.light);
    await tester.tap(find.text('Oscuro'));
    await tester.pumpAndSettle();
    expect(brillo(tester), Brightness.dark);
    expect(preferencias.choice, ThemeChoice.dark);
  });

  testWidgets('rf13.1 dice cuál está elegido y el paisaje lo muestra', (
    tester,
  ) async {
    await pumpApp(tester, FakeGoalsRepository());
    await tester.tap(find.byTooltip('Ajustes'));
    await tester.pumpAndSettle();
    SolMood animo() => tester.widget<SolScene>(find.byType(SolScene)).mood;
    expect(animo(), isNot(SolMood.moon));
    await tester.tap(find.text('Oscuro'));
    await tester.pumpAndSettle();
    expect(animo(), SolMood.moon);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Oscuro')),
      isSemantics(isButton: true, isSelected: true, hasTapAction: true),
    );
  });

  testWidgets('rf06.1 Ajustes muestra las horas de los avisos', (tester) async {
    await pumpApp(tester, FakeGoalsRepository());
    await tester.tap(find.byTooltip('Ajustes'));
    await tester.pumpAndSettle();
    expect(find.text('7:40 y 20:40'), findsOneWidget);
  });

  testWidgets('rf13.2 abre con el tema guardado', (tester) async {
    await pumpApp(
      tester,
      FakeGoalsRepository(),
      preferences: FakePreferences()..choice = ThemeChoice.dark,
    );
    expect(brillo(tester), Brightness.dark);
  });

  testWidgets('rf01.5 cerrar sesión avisa si hay cambios sin enviar', (
    tester,
  ) async {
    final local = FakeLocalData()
      ..currentOwner = 'ana'
      ..pending = true;
    await pumpApp(tester, FakeGoalsRepository(), local: local);
    await tester.tap(find.byTooltip('Ajustes'));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Cerrar sesión'));
    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();
    expect(find.text('¿Cerrar sesión?'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(local.pending, isTrue);

    await scrollTo(tester, find.text('Cerrar sesión'));
    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Cerrar sesión'));
    await tester.pumpAndSettle();
    expect(find.text('Crear cuenta'), findsOneWidget);
    expect(local.pending, isFalse);
  });

  testWidgets('s11 pregunta antes de borrar las metas de otra cuenta', (
    tester,
  ) async {
    final local = FakeLocalData()
      ..currentOwner = 'luis'
      ..goals = true;
    await pumpApp(tester, FakeGoalsRepository(), local: local);
    expect(
      find.text('Este teléfono tiene metas de otra cuenta'),
      findsOneWidget,
    );
    await tester.tap(find.text('Borrar y continuar'));
    await tester.pumpAndSettle();
    expect(find.byType(TodayPage), findsOneWidget);
    expect(local.currentOwner, 'ana');
  });
}

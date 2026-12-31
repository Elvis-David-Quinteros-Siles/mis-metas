import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations_es.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/today/presentation/daily_phrase.dart';

import '../../support/fake_goals_repository.dart';
import '../../support/fake_preferences.dart';
import '../../support/goals.dart';
import '../../support/pump_app.dart';

void main() {
  final hoy = d('2026-12-25');

  FakeGoalsRepository agua(
    int sumado, {
    CheckInStatus estado = CheckInStatus.none,
  }) => FakeGoalsRepository([
    TrackedGoal(
      goalOf(
        id: 'agua',
        text: 'Tomar agua',
        measure: const Quantity(3, 'vasos'),
        minimalVersion: '1 vaso',
      ),
      {hoy: estado},
      amounts: {hoy: (amount: sumado, target: 3)},
    ),
  ]);

  Future<void> tocar(WidgetTester tester, Finder destino) async {
    await tester.tap(destino);
    await tester.pumpAndSettle();
  }

  final hoja = find.byTooltip('Cambiar la cantidad de «Tomar agua»');

  testWidgets('rf20.2 cada toque suma uno y al llegar queda cumplida', (
    tester,
  ) async {
    await pumpApp(tester, agua(0));
    expect(find.text('0 de 3 vasos'), findsOneWidget);
    await tocar(tester, find.text('Tomar agua'));
    expect(find.text('1 de 3 vasos'), findsOneWidget);
    expect(find.text('0 de 1'), findsOneWidget);
    await tocar(tester, find.text('Tomar agua'));
    await tocar(tester, find.text('Tomar agua'));
    expect(find.text('3 de 3 vasos'), findsOneWidget);
    expect(find.text('1 de 1'), findsOneWidget);
  });

  testWidgets('rf20.2 un toque de más no borra lo sumado: abre la hoja', (
    tester,
  ) async {
    await pumpApp(tester, agua(3, estado: CheckInStatus.done));
    await tocar(tester, find.text('Tomar agua'));
    expect(find.text('Desmarcar'), findsOneWidget);
    await tocar(tester, find.byTooltip('Restar uno'));
    await tocar(tester, find.text('Completar'));
    expect(find.text('3 de 3 vasos'), findsOneWidget);
  });

  testWidgets('rf20.3 en la hoja se suma, se resta y se escribe', (
    tester,
  ) async {
    await pumpApp(tester, agua(1));
    await tocar(tester, hoja);
    await tocar(tester, find.byTooltip('Sumar uno'));
    expect(find.text('2 de 3 vasos'), findsOneWidget);
    await tocar(tester, find.byTooltip('Restar uno'));
    await tocar(tester, find.byTooltip('Restar uno'));
    expect(find.text('0 de 3 vasos'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '2');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('2 de 3 vasos'), findsOneWidget);
  });

  testWidgets('rf20.3 lo escrito cuenta aunque se toque sumar o se cierre', (
    tester,
  ) async {
    await pumpApp(tester, agua(0));
    await tocar(tester, hoja);
    await tester.enterText(find.byType(TextField), '1');
    await tocar(tester, find.byTooltip('Sumar uno'));
    expect(find.text('2 de 3 vasos'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '1');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('1 de 3 vasos'), findsOneWidget);
  });

  testWidgets('rf20.3 se completa de una vez y se desmarca', (tester) async {
    await pumpApp(tester, agua(1));
    await tocar(tester, hoja);
    await tocar(tester, find.text('Completar'));
    expect(find.text('3 de 3 vasos'), findsOneWidget);
    await tocar(tester, hoja);
    await tocar(tester, find.text('Desmarcar'));
    expect(find.text('0 de 3 vasos'), findsOneWidget);
  });

  testWidgets('rf20.3 la versión mínima conserva lo sumado', (tester) async {
    await pumpApp(tester, agua(1));
    await tocar(tester, hoja);
    await tocar(tester, find.text('Hacer «1 vaso»').last);
    expect(find.text('1 de 3 vasos'), findsOneWidget);
    expect(find.text('1 de 1'), findsOneWidget);
  });

  testWidgets('rf20.3 con lector de pantalla se suma, resta y completa', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpApp(tester, agua(1));
    final meta = find.semantics.byLabel(RegExp('Tomar agua\n1 de 3 vasos'));
    tester.semantics.customAction(
      meta,
      const CustomSemanticsAction(label: 'Restar uno'),
    );
    await tester.pumpAndSettle();
    expect(find.text('0 de 3 vasos'), findsOneWidget);
    tester.semantics.customAction(
      find.semantics.byLabel(RegExp('Tomar agua\n0 de 3 vasos')),
      const CustomSemanticsAction(label: 'Completar'),
    );
    await tester.pumpAndSettle();
    expect(find.text('3 de 3 vasos'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('rf20 una meta sencilla se sigue marcando con un toque', (
    tester,
  ) async {
    await pumpApp(tester, FakeGoalsRepository([TrackedGoal(goalOf(), {})]));
    await tocar(tester, find.text('Leer'));
    expect(find.text('1 de 1'), findsOneWidget);
    expect(find.byIcon(Icons.tune_rounded), findsNothing);
    await tocar(tester, find.text('Leer'));
    expect(find.text('0 de 1'), findsOneWidget);
  });

  testWidgets('rf20.1 en el formulario se elige cantidad y unidad', (
    tester,
  ) async {
    await pumpApp(tester, FakeGoalsRepository([TrackedGoal(goalOf(), {})]));
    await tocar(tester, find.byTooltip('Ver «Leer»'));
    await tocar(tester, find.byTooltip('Editar'));
    Future<void> bajarYTocar(Finder destino) async {
      await tester.ensureVisible(destino);
      await tester.pumpAndSettle();
      await tocar(tester, destino);
    }

    await bajarYTocar(find.text('Más detalles'));
    await bajarYTocar(find.text('Cantidad'));
    await tocar(tester, find.text('Guardar'));
    expect(find.text('Escribe un número del 2 al 999.'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, '¿Cuánto al día?'),
      '10',
    );
    await tester.enterText(
      find.widgetWithText(TextField, '¿De qué? (opcional)'),
      'páginas',
    );
    await bajarYTocar(find.text('Importante'));
    await tocar(tester, find.text('Guardar'));
    await tester.scrollUntilVisible(find.text('10 páginas al día'), 200);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('0 de 10 páginas'), findsOneWidget);
    expect(find.byIcon(Icons.star_rounded), findsOneWidget);
  });

  testWidgets('rf22.1 con 3 importantes no se puede elegir otra y se explica', (
    tester,
  ) async {
    await pumpApp(
      tester,
      FakeGoalsRepository([
        for (var i = 0; i < 3; i++)
          TrackedGoal(goalOf(id: 'i$i', text: 'Meta $i', important: true), {}),
        TrackedGoal(goalOf(), {}),
      ]),
    );
    await tester.scrollUntilVisible(
      find.byTooltip('Ver «Leer»'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.byTooltip('Ver «Leer»'));
    await tester.pumpAndSettle();
    await tocar(tester, find.byTooltip('Ver «Leer»'));
    await tocar(tester, find.byTooltip('Editar'));
    await tester.ensureVisible(find.text('Más detalles'));
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Más detalles'));
    expect(
      find.text('Ya tienes 3 metas importantes. Quita una para elegir otra.'),
      findsOneWidget,
    );
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).onChanged,
      isNull,
    );
  });

  testWidgets('rf22.3 la frase del día se ve y se apaga en Ajustes', (
    tester,
  ) async {
    final telefono = FakePreferences()..phrase = true;
    await pumpApp(tester, agua(0), preferences: telefono);
    final frase = find.text(phraseOf(AppLocalizationsEs(), hoy));
    expect(frase, findsOneWidget);
    await tocar(tester, find.byTooltip('Ajustes'));
    await tester.scrollUntilVisible(
      find.text('Frase del día'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tocar(tester, find.text('Frase del día'));
    expect(telefono.phrase, isFalse);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(frase, findsNothing);
  });

  test('rf22.3 la frase cambia cada día, sin repetir en un mes', () {
    final textos = AppLocalizationsEs();
    final mes = {
      for (var dia = 0; dia < 31; dia++) phraseOf(textos, hoy.addDays(dia)),
    };
    expect(mes, hasLength(31));
    // Un reloj atrasado no rompe nada.
    expect(phraseOf(textos, d('2020-02-29')), isNotEmpty);
  });

  test('rf22.4 ninguna frase es una cita ni nombra a su autor', () {
    for (final frase in AppLocalizationsEs().dailyPhrases.split('\n')) {
      expect(frase, isNot(matches(RegExp('[«»"“”—–()]'))), reason: frase);
    }
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/journal/domain/day_note.dart';
import 'package:mismetas/features/journal/domain/journal.dart';

import '../../support/fake_goals_repository.dart';
import '../../support/fake_journal.dart';
import '../../support/goals.dart';
import '../../support/pump_app.dart';

const _done = CheckInStatus.done;

void main() {
  final diciembre = d('2026-12-01');

  /// «Leer»: 28 días de diciembre y 2 de enero.
  FakeGoalsRepository metas({bool subida = false}) => FakeGoalsRepository([
    TrackedGoal(
      goalOf(
        measure: subida ? const Quantity(10, 'páginas') : null,
        ramp: subida ? Ramp(to: 20, by: 2, since: d('2026-12-20')) : null,
      ),
      {
        for (var dia = 1; dia <= 28; dia++) diciembre.addDays(dia - 1): _done,
        for (final dia in ['01', '02', '03', '04']) d('2027-01-$dia'): _done,
      },
    ),
    TrackedGoal(goalOf(id: 'b', text: 'Meditar'), {d('2026-12-24'): _done}),
    if (subida)
      TrackedGoal(
        goalOf(
          id: 'c',
          text: 'Escribir',
          measure: const Quantity(10, 'páginas'),
          ramp: Ramp(to: 20, by: 2, since: d('2026-12-20')),
        ),
        {for (var dia = 20; dia <= 30; dia++) d('2026-12-$dia'): _done},
      ),
  ]);

  Future<void> abrir(
    WidgetTester tester, {
    FakeGoalsRepository? con,
    FakeJournal? notas,
    String hoy = '2027-01-05',
  }) async {
    tester.view
      ..physicalSize = const Size(390, 1900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dia = d(hoy);
    await pumpApp(
      tester,
      con ?? metas(),
      journal: notas,
      now: () => DateTime(dia.year, dia.month, dia.day, 10),
    );
  }

  Future<void> tocar(WidgetTester tester, Object que) async {
    final destino = que is Finder ? que : find.text(que as String);
    await tester.ensureVisible(destino);
    await tester.pumpAndSettle();
    await tester.tap(destino);
    await tester.pumpAndSettle();
  }

  group('en Hoy', () {
    const oferta = 'Cómo fue tu diciembre';

    testWidgets('rf33.6 se ofrece los primeros 7 días', (tester) async {
      await abrir(tester, hoy: '2027-01-07');
      expect(find.text(oferta), findsOneWidget);
      expect(find.text('1 día de sol. ¿Lo vemos?'), findsOneWidget);
    });

    testWidgets('rf33.6 el octavo día ya no', (tester) async {
      await abrir(tester, hoy: '2027-01-08');
      expect(find.text(oferta), findsNothing);
    });

    testWidgets('rf33.6 «Ahora no» no la ofrece otra vez', (tester) async {
      final notas = FakeJournal();
      await abrir(tester, notas: notas);
      await tocar(tester, 'Ahora no');
      expect(find.text(oferta), findsNothing);
      expect(notas.journal.offeredMonth, diciembre);
    });

    testWidgets('rf33.6 «Ver» la abre y tampoco se repite', (tester) async {
      final notas = FakeJournal();
      await abrir(tester, notas: notas);
      await tocar(tester, 'Ver');
      expect(find.text('Tu diciembre'), findsOneWidget);
      expect(notas.journal.offeredMonth, diciembre);
      await tocar(tester, 'Listo');
      expect(find.text(oferta), findsNothing);
    });

    testWidgets('s143 un mes sin nada no se ofrece', (tester) async {
      await abrir(
        tester,
        con: FakeGoalsRepository([TrackedGoal(goalOf(), const {})]),
      );
      expect(find.textContaining('Cómo fue'), findsNothing);
    });

    testWidgets('rf33.6 una sola oferta: subir poco a poco espera', (
      tester,
    ) async {
      await abrir(
        tester,
        con: metas(subida: true),
        notas: FakeJournal(offeredYear: 2026),
      );
      expect(find.text(oferta), findsOneWidget);
      expect(find.text('Subir a 12'), findsNothing);
      await tocar(tester, 'Ahora no');
      // Aunque dos metas ya puedan subir.
      expect(find.text('Subir a 12'), findsOneWidget);
    });
  });

  group('en «Tu mes»', () {
    testWidgets('rf33.3 compara con los mismos días del mes anterior', (
      tester,
    ) async {
      await abrir(tester);
      await tocar(tester, 'Tu mes');
      expect(find.text('Hasta el día 5'), findsOneWidget);
      expect(
        find.text('Enero, junto a los mismos días de diciembre'),
        findsOneWidget,
      );
      expect(find.text('Días cumplidos'), findsOneWidget);
      expect(find.text('antes 5'), findsOneWidget);
    });

    testWidgets('rf33.4 con menos no hay rojo, flechas ni comentarios', (
      tester,
    ) async {
      await abrir(tester);
      await tocar(tester, 'Tu mes');
      final tarjeta = find.ancestor(
        of: find.text('Días cumplidos'),
        matching: find.byType(Card),
      );
      expect(
        find.descendant(of: tarjeta, matching: find.byType(Icon)),
        findsNothing,
      );
      final textos = tester.widgetList<Text>(
        find.descendant(of: tarjeta, matching: find.byType(Text)),
      );
      expect(textos.map((t) => t.data), [
        'Hasta el día 5',
        'Enero, junto a los mismos días de diciembre',
        'Días cumplidos',
        '4',
        'antes 5',
        'Días de sol',
        '0',
        'antes 0',
      ]);
      final tema = Theme.of(tester.element(tarjeta)).colorScheme;
      for (final texto in textos) {
        expect(texto.style?.color, isNot(tema.primary));
        expect(texto.style?.color, isNot(tema.error));
      }
    });

    testWidgets('s143 el primer mes no se compara', (tester) async {
      await abrir(tester, hoy: '2026-12-25');
      await tocar(tester, 'Tu mes');
      expect(find.text('Días cumplidos'), findsNothing);
      expect(find.textContaining('Cómo fue'), findsNothing);
    });

    testWidgets('rf33.6 la revisión siempre se puede abrir', (tester) async {
      await abrir(tester, hoy: '2027-01-20');
      await tocar(tester, 'Tu mes');
      await tocar(tester, 'Cómo fue diciembre');
      expect(find.text('Tu diciembre'), findsOneWidget);
      await tocar(tester, find.byType(BackButton));
      await tocar(tester, find.byTooltip('Mes anterior'));
      expect(find.text('Cómo fue diciembre'), findsOneWidget);
    });
  });

  group('la revisión', () {
    FakeJournal conNotas() => FakeJournal(
      notes: [
        for (final (fecha, texto, animo) in [
          ('2026-12-03', 'Primera semana', Mood.happy),
          ('2026-12-10', 'Lectura larga', Mood.happy),
          ('2026-12-24', 'Cena en casa', Mood.calm),
          ('2027-01-02', 'De enero', Mood.tough),
        ])
          DayNote(d(fecha), text: texto, mood: animo),
      ],
    );

    Future<void> verla(WidgetTester tester, FakeJournal notas) async {
      await abrir(tester, notas: notas, hoy: '2027-01-20');
      await tocar(tester, 'Tu mes');
      await tocar(tester, 'Cómo fue diciembre');
    }

    testWidgets('rf33.5 reúne lo cumplido, los ánimos y las notas', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await verla(tester, conNotas());
      expect(find.text('29'), findsOneWidget);
      expect(find.text('días cumplidos'), findsOneWidget);
      expect(find.text('La más constante'), findsOneWidget);
      expect(find.text('28 de 31 días'), findsOneWidget);
      expect(find.bySemanticsLabel('Feliz: 2'), findsOneWidget);
      expect(find.bySemanticsLabel('En calma: 1'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Un día duro')), findsNothing);
      expect(find.text('Cena en casa'), findsNothing);
      await tocar(tester, 'Ver las 3 notas');
      expect(find.text('Cena en casa'), findsOneWidget);
      expect(find.text('De enero'), findsNothing);
      handle.dispose();
    });

    testWidgets('rf33.5 las dos preguntas son opcionales', (tester) async {
      final notas = conNotas();
      await verla(tester, notas);
      await tocar(tester, 'Listo');
      expect(notas.journal.reviews, isEmpty);
      await tocar(tester, 'Cómo fue diciembre');
      await tester.enterText(find.byType(TextField).first, 'Madrugar');
      await tocar(tester, 'Listo');
      expect(
        notas.journal.reviews[diciembre],
        MonthReview(diciembre, helped: 'Madrugar'),
      );
      await tocar(tester, 'Cómo fue diciembre');
      expect(find.widgetWithText(TextField, 'Madrugar'), findsOneWidget);
    });

    testWidgets('rf33.5 volver atrás tampoco pierde lo escrito', (
      tester,
    ) async {
      final notas = conNotas();
      await verla(tester, notas);
      await tester.enterText(find.byType(TextField).last, 'Dormir más');
      await tocar(tester, find.byType(BackButton));
      expect(notas.journal.reviewOf(diciembre).change, 'Dormir más');
    });
  });

  group('tu mejor hora', () {
    Future<void> detalle(WidgetTester tester, int dias, int hora) async {
      final inicio = d('2026-12-08');
      await abrir(
        tester,
        hoy: '2026-12-25',
        con: FakeGoalsRepository([
          TrackedGoal(
            goalOf(),
            {for (var i = 0; i < dias; i++) inicio.addDays(i): _done},
            hours: {for (var i = 0; i < dias; i++) inicio.addDays(i): hora},
          ),
        ]),
      );
      await tocar(tester, find.byTooltip('Ver «Leer»'));
    }

    for (final (hora, texto) in [
      (7, 'De 7 a 9 de la mañana'),
      (0, 'De 12 de la noche a 2 de la madrugada'),
      (11, 'De 11 de la mañana a 1 de la tarde'),
      (22, 'De 10 a 12 de la noche'),
    ]) {
      testWidgets('rf33.1 con 10 días: $texto', (tester) async {
        await detalle(tester, 10, hora);
        expect(find.text('Tu mejor hora'), findsOneWidget);
        expect(find.text(texto), findsOneWidget);
      });
    }

    testWidgets('rf33.1 con menos de 10 días no muestra nada', (tester) async {
      await detalle(tester, 9, 7);
      expect(find.text('Tu mejor hora'), findsNothing);
    });
  });
}

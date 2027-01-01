import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/journal/domain/day_note.dart';
import 'package:mismetas/features/journal/domain/letter.dart';
import 'package:mismetas/features/journal/domain/win.dart';
import 'package:mismetas/features/planner/domain/planner.dart';

import '../../support/fake_goals_repository.dart';
import '../../support/fake_journal.dart';
import '../../support/fake_planner.dart';
import '../../support/goals.dart';
import '../../support/pump_app.dart';

void main() {
  const secreto = 'Lo que pensaba en julio';

  Letter carta(String abre, {String id = 'c', String? abierta}) => Letter(
    id: id,
    text: secreto,
    writtenOn: d('2026-07-08'),
    openOn: d(abre),
    openedOn: abierta == null ? null : d(abierta),
  );

  FakeGoalsRepository metas() => FakeGoalsRepository([
    TrackedGoal(goalOf(), {
      for (var dia = 1; dia <= 9; dia++) d('2026-12-0$dia'): CheckInStatus.done,
    }),
  ]);

  Future<void> abrir(
    WidgetTester tester,
    FakeJournal diario, {
    String hoy = '2027-01-20',
    FakePlanner? planes,
    FakeGoalsRepository? con,
  }) async {
    tester.view
      ..physicalSize = const Size(390, 2400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dia = d(hoy);
    await pumpApp(
      tester,
      con ?? metas(),
      journal: diario,
      planner: planes,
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

  Future<void> recuerdos(WidgetTester tester, [String? pestana]) async {
    await tocar(tester, 'Tu mes');
    await tocar(tester, 'Recuerdos');
    if (pestana != null) await tocar(tester, pestana);
  }

  /// Todo lo que diría el lector de pantalla.
  String leido(WidgetTester tester) {
    final textos = StringBuffer();
    void visitar(SemanticsNode nodo) {
      final datos = nodo.getSemanticsData();
      textos.writeln([datos.label, datos.value, datos.hint, datos.tooltip]);
      nodo.visitChildren((hijo) {
        visitar(hijo);
        return true;
      });
    }

    visitar(
      tester
          .binding
          .renderViews
          .single
          .owner!
          .semanticsOwner!
          .rootSemanticsNode!,
    );
    return textos.toString();
  }

  group('una carta cerrada', () {
    testWidgets('rf34.2 dice cuándo se abre, no lo que dice', (tester) async {
      final handle = tester.ensureSemantics();
      await abrir(tester, FakeJournal(letters: [carta('2027-07-08')]));
      await recuerdos(tester);
      expect(find.text('Te espera el 8 de julio'), findsOneWidget);
      expect(find.textContaining(secreto), findsNothing);
      expect(leido(tester), contains('Te espera el 8 de julio'));
      expect(leido(tester), isNot(contains(secreto)));
      await tocar(tester, 'Te espera el 8 de julio');
      expect(leido(tester), isNot(contains(secreto)));
      handle.dispose();
    });

    testWidgets('rf34.2 se borra solo si la persona lo confirma', (
      tester,
    ) async {
      final diario = FakeJournal(letters: [carta('2027-07-08')]);
      await abrir(tester, diario);
      await recuerdos(tester);
      await tocar(tester, find.byTooltip('Borrar la carta'));
      await tocar(tester, 'Ahora no');
      expect(diario.journal.letters, hasLength(1));
      await tocar(tester, find.byTooltip('Borrar la carta'));
      await tocar(tester, 'Borrar');
      expect(diario.journal.letters, isEmpty);
    });
  });

  group('el día de la carta', () {
    testWidgets('rf34.3 Hoy la ofrece y se abre con un toque', (tester) async {
      final diario = FakeJournal(letters: [carta('2027-01-20')]);
      final handle = tester.ensureSemantics();
      await abrir(tester, diario);
      expect(find.text('Tienes una carta'), findsOneWidget);
      expect(leido(tester), isNot(contains(secreto)));
      await tocar(tester, 'Tienes una carta');
      expect(find.text(secreto), findsOneWidget);
      expect(find.text('Escrita el 8 de julio de 2026'), findsOneWidget);
      expect(diario.journal.letters.single.openedOn, d('2027-01-20'));
      await tocar(tester, find.byType(BackButton));
      expect(find.text('Tienes una carta'), findsNothing);
      await recuerdos(tester);
      await tocar(tester, find.textContaining(secreto));
      expect(find.text('De ti, para ti'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('rf34.3 el día anterior todavía no', (tester) async {
      await abrir(tester, FakeJournal(letters: [carta('2027-01-21')]));
      expect(find.text('Tienes una carta'), findsNothing);
    });

    testWidgets('rf34.3 también se abre desde Recuerdos', (tester) async {
      final diario = FakeJournal(letters: [carta('2027-01-10')]);
      await abrir(tester, diario);
      await recuerdos(tester);
      await tocar(tester, 'Ya puedes abrirla');
      expect(find.text(secreto), findsOneWidget);
    });

    testWidgets('rf34.3 si no se guarda, sigue cerrada y se dice', (
      tester,
    ) async {
      final diario = FakeJournal(letters: [carta('2027-01-20')])..fails = true;
      await abrir(tester, diario);
      await tocar(tester, 'Tienes una carta');
      expect(find.text(secreto), findsNothing);
      expect(find.textContaining('No pudimos guardarlo'), findsOneWidget);
    });
  });

  group('una sola oferta en Hoy', () {
    testWidgets('s154 carta, revisión y año, en ese orden', (tester) async {
      final diario = FakeJournal(letters: [carta('2027-01-05')]);
      await abrir(tester, diario, hoy: '2027-01-05');
      const ofertas = [
        'Tienes una carta',
        'Cómo fue tu diciembre',
        'Así fue tu 2026',
      ];
      void soloEsta(String? una) {
        for (final oferta in ofertas) {
          expect(
            find.text(oferta),
            oferta == una ? findsOneWidget : findsNothing,
          );
        }
      }

      soloEsta(ofertas[0]);
      await tocar(tester, ofertas[0]);
      await tocar(tester, find.byType(BackButton));
      soloEsta(ofertas[1]);
      await tocar(tester, 'Ahora no');
      soloEsta(ofertas[2]);
      await tocar(tester, 'Ahora no');
      soloEsta(null);
      expect(diario.journal.offeredYear, 2026);
    });

    testWidgets('rf34.6 el resumen se ofrece del 26 al 15', (tester) async {
      await abrir(tester, FakeJournal(), hoy: '2027-01-15');
      expect(find.text('Así fue tu 2026'), findsOneWidget);
      await tocar(tester, 'Ver');
      expect(find.text('2026'), findsOneWidget);
      await tocar(tester, find.byType(BackButton));
      expect(find.text('Así fue tu 2026'), findsNothing);
    });

    testWidgets('rf34.6 el 16 de enero ya no', (tester) async {
      await abrir(tester, FakeJournal(), hoy: '2027-01-16');
      expect(find.text('Así fue tu 2026'), findsNothing);
    });
  });

  group('escribir una carta', () {
    Future<void> escribir(WidgetTester tester, FakeJournal diario) async {
      await abrir(tester, diario, hoy: '2027-01-08');
      await recuerdos(tester);
      await tocar(tester, 'Escribir una carta');
    }

    testWidgets('s155 por defecto se abre en 6 meses', (tester) async {
      final diario = FakeJournal();
      await escribir(tester, diario);
      expect(find.text('La abrirás el 8 de julio.'), findsOneWidget);
      await tester.enterText(find.byType(TextField), ' Hola, yo ');
      await tocar(tester, 'Cerrar la carta');
      final Letter(:text, :openOn, :isOpened) = diario.journal.letters.single;
      expect((text, openOn, isOpened), ('Hola, yo', d('2027-07-08'), false));
      expect(find.text('Te espera el 8 de julio'), findsOneWidget);
      expect(find.text('Hola, yo'), findsNothing);
    });

    testWidgets('s155 se puede elegir 1 mes o 1 año', (tester) async {
      await escribir(tester, FakeJournal());
      await tocar(tester, 'En 1 mes');
      expect(find.text('La abrirás el 8 de febrero.'), findsOneWidget);
      await tocar(tester, 'En 1 año');
      expect(find.text('La abrirás el 8 de enero de 2028.'), findsOneWidget);
    });

    testWidgets('rf34.1 otra fecha, desde 7 días después', (tester) async {
      final diario = FakeJournal();
      await escribir(tester, diario);
      await tocar(tester, 'Otra fecha');
      final calendario = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      expect(calendario.firstDate, DateTime(2027, 1, 15));
      expect(calendario.lastDate, DateTime(2032, 1, 8));
      await tocar(
        tester,
        MaterialLocalizations.of(tester.element(find.byType(DatePickerDialog)))
            .okButtonLabel,
      );
      await tester.enterText(find.byType(TextField), 'Hola');
      await tocar(tester, 'Cerrar la carta');
      expect(diario.journal.letters, hasLength(1));
    });

    testWidgets('rf34.1 vacía no se guarda', (tester) async {
      final diario = FakeJournal();
      await escribir(tester, diario);
      await tocar(tester, 'Cerrar la carta');
      expect(find.text('Escribe algo para tu carta.'), findsOneWidget);
      expect(diario.journal.letters, isEmpty);
    });

    testWidgets('s155 salir a medias pregunta antes de perderla', (
      tester,
    ) async {
      await escribir(tester, FakeJournal());
      await tester.enterText(find.byType(TextField), 'A medias');
      await tocar(tester, find.byType(BackButton));
      await tocar(tester, 'Seguir escribiendo');
      expect(find.text('A medias'), findsOneWidget);
      await tocar(tester, find.byType(BackButton));
      await tocar(tester, 'Salir sin guardarla');
      expect(find.text('Escribir una carta'), findsOneWidget);
    });
  });

  group('«Lo logré»', () {
    testWidgets('rf34.4 junta lo escrito y las metas grandes', (tester) async {
      await abrir(
        tester,
        FakeJournal(
          wins: [
            Win(id: 'a', text: 'Mi primer trabajo', date: d('2019-03-04')),
          ],
        ),
        planes: FakePlanner([
          Project(id: 'p', name: 'La tesis', finishedOn: d('2026-12-20')),
          const Project(id: 'q', name: 'Sin terminar'),
        ]),
      );
      await recuerdos(tester, 'Lo logré');
      expect(find.text('2 cosas que lograste'), findsOneWidget);
      expect(find.text('20 de diciembre · Meta grande'), findsOneWidget);
      expect(find.text('2019'), findsOneWidget);
      expect(find.text('4 de marzo'), findsOneWidget);
      expect(find.text('Sin terminar'), findsNothing);
      await tocar(tester, 'La tesis');
      expect(find.text('Recuerdos'), findsNothing);
    });

    testWidgets('rf34.4 se agrega, se cambia y se borra', (tester) async {
      final diario = FakeJournal();
      await abrir(tester, diario);
      await recuerdos(tester, 'Lo logré');
      await tocar(tester, 'Agregar algo');
      await tocar(tester, 'Guardar');
      expect(find.text('Escribe qué lograste.'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Corrí 5 km');
      await tocar(tester, 'Guardar');
      expect(diario.journal.wins.single.date, d('2027-01-20'));
      await tocar(tester, 'Corrí 5 km');
      await tester.enterText(find.byType(TextField), 'Corrí 6 km');
      await tocar(tester, 'Guardar');
      expect(diario.journal.wins.single.text, 'Corrí 6 km');
      await tocar(tester, 'Corrí 6 km');
      await tocar(tester, 'Borrar');
      await tocar(tester, find.text('Borrar').last);
      expect(diario.journal.wins, isEmpty);
    });
  });

  testWidgets('rf34 las notas, por mes y de la más nueva a la más antigua', (
    tester,
  ) async {
    await abrir(
      tester,
      FakeJournal(
        notes: [
          DayNote(d('2026-12-24'), text: 'Cena en casa', mood: Mood.radiant),
          DayNote(d('2027-01-19'), text: 'Llamé a mi hermana'),
          DayNote(d('2027-01-18'), mood: Mood.calm),
        ],
      ),
    );
    await recuerdos(tester, 'Notas');
    double alto(String texto) => tester.getTopLeft(find.text(texto)).dy;
    expect(alto('Enero 2027'), lessThan(alto('Llamé a mi hermana')));
    expect(alto('Llamé a mi hermana'), lessThan(alto('En calma')));
    expect(alto('En calma'), lessThan(alto('Diciembre 2026')));
    expect(alto('Diciembre 2026'), lessThan(alto('Cena en casa')));
    await tocar(tester, 'Llamé a mi hermana');
    expect(find.text('Tu nota del 19 de enero'), findsOneWidget);
  });

  testWidgets('s153 sin metas también se llega a Recuerdos', (tester) async {
    await abrir(tester, FakeJournal(), con: FakeGoalsRepository([]));
    await recuerdos(tester);
    expect(find.text('Escribir una carta'), findsOneWidget);
  });

  group('el resumen del año', () {
    testWidgets('rf34.5 reúne lo del año', (tester) async {
      await abrir(
        tester,
        FakeJournal(
          wins: [
            Win(id: 'a', text: 'Corrí 5 km', date: d('2026-12-01')),
            Win(id: 'b', text: 'De otro año', date: d('2025-12-01')),
          ],
        ),
        planes: FakePlanner([
          Project(id: 'p', name: 'La tesis', finishedOn: d('2026-12-20')),
        ]),
      );
      await tocar(tester, 'Tu mes');
      await tocar(tester, 'Así fue tu 2026');
      for (final texto in [
        '2026',
        'días cumplidos',
        'días de sol',
        'meta grande terminada',
        'Tu mejor racha',
        '9 días seguidos',
        'Leer',
        'Corrí 5 km',
        'La tesis',
      ]) {
        expect(find.text(texto), findsOneWidget, reason: texto);
      }
      expect(find.text('De otro año'), findsNothing);
      await tocar(tester, 'Escríbele a tu yo del futuro');
      expect(find.text('Cerrar la carta'), findsOneWidget);
    });

    testWidgets('s156 un año en curso dice cómo va', (tester) async {
      await abrir(tester, FakeJournal(), hoy: '2026-12-25');
      await tocar(tester, 'Tu mes');
      await tocar(tester, 'Así va tu 2026');
      expect(find.text('Así va tu'), findsOneWidget);
    });

    testWidgets('s152 un año vacío se abre sin regañar', (tester) async {
      await abrir(tester, FakeJournal(), hoy: '2027-03-20');
      await tocar(tester, 'Tu mes');
      await tocar(tester, 'Así va tu 2027');
      expect(
        find.text('Aquí verás lo que vayas logrando este año.'),
        findsOneWidget,
      );
      expect(find.text('0'), findsNothing);
    });
  });
}

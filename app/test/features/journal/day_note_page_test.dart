import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/journal/domain/day_note.dart';
import 'package:mismetas/features/journal/presentation/mood_sun.dart';
import 'package:mismetas/features/planner/domain/planner.dart';

import '../../support/fake_goals_repository.dart';
import '../../support/fake_journal.dart';
import '../../support/fake_planner.dart';
import '../../support/goals.dart';
import '../../support/pump_app.dart';

void main() {
  final hoy = d('2026-12-25');
  late FakeGoalsRepository metas;

  Future<void> abrir(
    WidgetTester tester, {
    FakeJournal? notas,
    FakePlanner? planes,
    bool descanso = false,
  }) async {
    tester.view
      ..physicalSize = const Size(390, 1500)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    metas = FakeGoalsRepository([
      TrackedGoal(
        goalOf(createdOn: '2026-12-01'),
        const {},
        restDays: {if (descanso) hoy},
      ),
    ]);
    await pumpApp(tester, metas, journal: notas, planner: planes);
  }

  Future<void> tocar(WidgetTester tester, Object que) async {
    final destino = que is Finder ? que : find.text(que as String);
    await tester.ensureVisible(destino);
    await tester.pumpAndSettle();
    await tester.tap(destino);
    await tester.pumpAndSettle();
  }

  Future<void> irAlDia(WidgetTester tester, int dia) async {
    await tocar(tester, 'Tu mes');
    await tocar(tester, 'Por día');
    for (var i = 25; i > dia; i--) {
      await tocar(tester, find.byTooltip('Día anterior'));
    }
  }

  FakeJournal conNota(String fecha, {String text = 'Hola', Mood? mood}) =>
      FakeJournal(
        notes: [DayNote(d(fecha), text: text, mood: mood)],
      );

  final tarea = FakePlanner([Task(id: 't', text: 'Llamar', plannedOn: hoy)]);

  group('en Hoy', () {
    testWidgets('rnf16 sin planes ni notas no aparece nada nuevo', (
      tester,
    ) async {
      await abrir(tester);
      expect(find.text('Cerrar el día'), findsNothing);
    });

    testWidgets('rf32.5 no cumplir no cambia lo que se ofrece', (tester) async {
      await abrir(tester, planes: tarea);
      await tocar(tester, '24');
      expect(find.text('Cerrar el día'), findsNothing);
      for (final texto in ['¿Cómo fue tu día?', '¿Quieres anotar algo?']) {
        expect(find.text(texto), findsNothing);
      }
    });

    testWidgets('s147 quien ya usa los planes lo ve', (tester) async {
      await abrir(tester, planes: tarea);
      expect(find.text('Cerrar el día'), findsOneWidget);
      expect(find.text('Preparar mañana'), findsNothing);
    });

    testWidgets('s147 con notas se ve también en descanso', (tester) async {
      await abrir(tester, notas: conNota('2026-12-10'), descanso: true);
      expect(find.text('Cómo fue tu día de descanso'), findsOneWidget);
      await tocar(tester, 'Cerrar el día');
      expect(find.text('Preparar mañana'), findsNothing);
      expect(find.text('Con cansancio'), findsOneWidget);
    });
  });

  group('cerrar el día', () {
    testWidgets('rf32.1 se guarda el ánimo y la nota', (tester) async {
      final notas = FakeJournal();
      await abrir(tester, notas: notas, planes: tarea);
      await tocar(tester, 'Cerrar el día');
      expect(find.text('Toca uno, o ninguno.'), findsOneWidget);
      await tocar(tester, 'En calma');
      expect(
        find.text('En calma. Tócalo otra vez para quitarlo.'),
        findsOneWidget,
      );
      await tester.enterText(find.byType(TextField), ' Cené en casa ');
      await tocar(tester, 'Listo');
      expect(
        notas.journal.notes[hoy],
        DayNote(hoy, text: 'Cené en casa', mood: Mood.calm),
      );
      expect(find.text('Ya lo anotaste. Puedes cambiarlo.'), findsOneWidget);
    });

    testWidgets('rf32.2 los cinco tienen dibujo y nombre, sin rojo', (
      tester,
    ) async {
      await abrir(tester, planes: tarea);
      await tocar(tester, 'Cerrar el día');
      expect(
        tester.widgetList<MoodSun>(find.byType(MoodSun)).map((s) => s.mood),
        containsAll(Mood.values),
      );
      for (final nombre in [
        'Radiante',
        'Feliz',
        'En calma',
        'Con cansancio',
        'Un día duro',
      ]) {
        final texto = find.text(nombre);
        expect(texto, findsOneWidget);
        expect(
          tester.renderObject<RenderParagraph>(texto).text.style?.color,
          isNot(Theme.of(tester.element(texto)).colorScheme.error),
        );
      }
    });

    testWidgets('rf32.1 se puede cerrar sin elegir nada', (tester) async {
      final notas = FakeJournal();
      await abrir(tester, notas: notas, planes: tarea);
      await tocar(tester, 'Cerrar el día');
      await tocar(tester, 'Listo');
      expect(notas.saves, 0);
      expect(find.text('Cómo fue hoy y qué va primero mañana'), findsOneWidget);
    });

    testWidgets('rf32.3 quitar el ánimo y el texto la borra', (tester) async {
      final notas = conNota('2026-12-25', mood: Mood.happy);
      await abrir(tester, notas: notas);
      await tocar(tester, 'Cerrar el día');
      await tocar(tester, 'Feliz');
      await tester.enterText(find.byType(TextField), '');
      await tocar(tester, 'Listo');
      expect(notas.journal.notes, isEmpty);
    });

    testWidgets('rf32.1 volver atrás o preparar mañana no pierde lo escrito', (
      tester,
    ) async {
      final notas = FakeJournal();
      await abrir(tester, notas: notas, planes: tarea);
      await tocar(tester, 'Cerrar el día');
      await tester.enterText(find.byType(TextField), 'Uno');
      await tocar(tester, 'Preparar mañana');
      expect(notas.journal.noteOn(hoy).text, 'Uno');
      await tocar(tester, 'Listo, a descansar');
      await tester.enterText(find.byType(TextField), 'Dos');
      await tocar(tester, find.byType(BackButton));
      expect(notas.journal.noteOn(hoy).text, 'Dos');
    });

    testWidgets('rf32.1 si no se pudo guardar, lo dice y sigue ahí', (
      tester,
    ) async {
      final notas = FakeJournal()..fails = true;
      await abrir(tester, notas: notas, planes: tarea);
      await tocar(tester, 'Cerrar el día');
      await tester.enterText(find.byType(TextField), 'Uno');
      await tocar(tester, 'Listo');
      expect(
        find.text('No pudimos guardarlo. Inténtalo otra vez.'),
        findsOneWidget,
      );
      expect(find.text('Uno'), findsOneWidget);
    });
  });

  group('dos teléfonos', () {
    final mia = DayNote(d('2026-12-10'), text: 'La mía', mood: Mood.calm);

    testWidgets('s110 se ven las dos y se elige', (tester) async {
      final notas = FakeJournal(
        notes: [DayNote(mia.date, text: 'La otra')],
        conflicts: [mia],
      );
      await abrir(tester, notas: notas);
      // Aunque sea de otro día, se avisa en Hoy en el mismo lugar.
      expect(find.text('Cerrar el día'), findsNothing);
      await tocar(tester, 'Tu nota del 10 de diciembre');
      expect(find.text('La mía'), findsOneWidget);
      expect(find.text('La otra'), findsOneWidget);
      await tocar(tester, find.text('Dejar esta').first);
      expect(notas.journal.noteOn(mia.date), mia);
      expect(notas.journal.conflicts, isEmpty);
      expect(find.text('Cerrar el día'), findsOneWidget);
    });

    testWidgets('s110 volver sin elegir guarda las dos', (tester) async {
      final notas = FakeJournal(
        notes: [DayNote(mia.date, text: 'La otra')],
        conflicts: [mia],
      );
      await abrir(tester, notas: notas);
      await tocar(tester, 'Tu nota del 10 de diciembre');
      await tocar(tester, find.byType(BackButton));
      expect(notas.journal.conflicts, {mia.date: mia});
      expect(notas.saves, 0);
    });

    testWidgets('s110 si llega otra mientras se escribe, se ven las dos', (
      tester,
    ) async {
      final notas = FakeJournal();
      await abrir(tester, notas: notas, planes: tarea);
      await tocar(tester, 'Cerrar el día');
      await tester.enterText(find.byType(TextField), 'La mía');
      notas.receive(DayNote(hoy, text: 'La otra'));
      await tester.pumpAndSettle();
      await tocar(tester, find.text('Dejar esta').last);
      expect(notas.journal.noteOn(hoy).text, 'La otra');
    });

    testWidgets('s110 si no se escribió nada, entra la que llega', (
      tester,
    ) async {
      final notas = FakeJournal();
      await abrir(tester, notas: notas, planes: tarea);
      await tocar(tester, 'Cerrar el día');
      notas.receive(DayNote(hoy, text: 'La otra', mood: Mood.happy));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextField, 'La otra'), findsOneWidget);
      expect(find.text('Dejar esta'), findsNothing);
    });
  });

  group('en «Tu mes»', () {
    testWidgets('s147 la primera nota se escribe desde un día', (tester) async {
      final notas = FakeJournal();
      await abrir(tester, notas: notas);
      await irAlDia(tester, 19);
      await tocar(tester, 'Anotar algo de este día');
      expect(find.text('¿Cómo fue ese día?'), findsOneWidget);
      expect(find.text('Preparar mañana'), findsNothing);
      await tocar(tester, 'Un día duro');
      await tocar(tester, 'Listo');
      expect(notas.journal.noteOn(d('2026-12-19')).mood, Mood.tough);
      expect(find.text('Cambiar'), findsOneWidget);
    });

    testWidgets('rf32.3 después de 6 días se lee y se borra', (tester) async {
      final notas = conNota('2026-12-18', text: 'Un buen día');
      await abrir(tester, notas: notas);
      await irAlDia(tester, 18);
      expect(find.text('Un buen día'), findsOneWidget);
      expect(find.text('Cambiar'), findsNothing);
      await tocar(tester, 'Borrar la nota');
      expect(find.text('¿Borrar esta nota?'), findsOneWidget);
      await tocar(tester, 'Borrar');
      expect(notas.journal.notes, isEmpty);
      // Vacío y antiguo: no se ofrece escribir.
      expect(find.text('Anotar algo de este día'), findsNothing);
    });
  });

  group('motivo', () {
    Future<void> hoyNo(WidgetTester tester) async {
      await tocar(tester, '¿Un día difícil?');
      await tocar(tester, 'Hoy no puedo');
    }

    testWidgets('rf32.4 se elige uno al usar «Hoy no puedo»', (tester) async {
      await abrir(tester);
      await hoyNo(tester);
      expect(find.text('Leer te espera la próxima vez.'), findsOneWidget);
      await tocar(tester, 'Cansancio');
      await tocar(tester, 'Listo');
      expect(metas.goals.single.reasons[hoy], (
        reason: SkipReason.tired,
        text: null,
      ));
      expect(find.text('Cansancio. La vemos la próxima vez.'), findsOneWidget);
    });

    testWidgets('rf32.4 se puede cerrar sin elegir', (tester) async {
      await abrir(tester);
      await hoyNo(tester);
      await tocar(tester, 'Listo');
      expect(metas.goals.single.skipped, {hoy});
      expect(metas.goals.single.reasons, isEmpty);
    });

    testWidgets('rf32.4 «Otro» se cuenta en pocas palabras', (tester) async {
      await abrir(tester);
      await hoyNo(tester);
      expect(find.byType(TextField), findsNothing);
      await tocar(tester, 'Otro');
      await tester.enterText(find.byType(TextField), 'Vino mi hermana');
      await tocar(tester, 'Listo');
      expect(metas.goals.single.reasons[hoy]?.text, 'Vino mi hermana');
    });

    testWidgets('rf32.4 también desde el detalle', (tester) async {
      await abrir(tester);
      await tocar(tester, find.byTooltip('Ver «Leer»'));
      await tocar(tester, 'Hoy no puedo');
      await tocar(tester, 'Sin tiempo');
      await tocar(tester, 'Listo');
      expect(metas.goals.single.reasons[hoy]?.reason, SkipReason.noTime);
    });

    testWidgets('s148 corregir un día anterior no pregunta por qué', (
      tester,
    ) async {
      await abrir(tester);
      await tocar(tester, '22');
      await tocar(tester, '¿Un día difícil?');
      await tocar(tester, 'Ese día no pude');
      expect(metas.goals.single.skipped, {d('2026-12-22')});
      expect(find.textContaining('por qué'), findsNothing);
    });
  });
}

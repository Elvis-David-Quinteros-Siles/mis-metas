import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/sol/sol_scene.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/progress/domain/challenge.dart';
import 'package:mismetas/features/progress/domain/plant.dart';
import 'package:mismetas/features/progress/domain/reward.dart';
import 'package:mismetas/features/progress/presentation/plant_painter.dart';

import '../../support/fake_goals_repository.dart';
import '../../support/fake_progress_repository.dart';
import '../../support/goals.dart';
import '../../support/pump_app.dart';

void main() {
  final hoy = d('2026-12-25');

  /// «Leer», con los [dias] anteriores a hoy cumplidos.
  FakeGoalsRepository leer(int dias) => FakeGoalsRepository([
    TrackedGoal(goalOf(createdOn: '2026-06-01'), {
      for (var atras = 1; atras <= dias; atras++)
        hoy.addDays(-atras): CheckInStatus.done,
    }),
  ]);

  Challenge reto({int dias = 21, String desde = '2026-12-01'}) => Challenge(
    id: 'reto-1',
    goalId: 'meta-1',
    days: dias,
    startedOn: d(desde),
  );

  Reward premio(String texto, {int? logro, String? reto}) => Reward(
    id: 'premio-$texto',
    goalId: 'meta-1',
    milestone: logro,
    challengeId: reto,
    text: texto,
  );

  Future<void> abrir(
    WidgetTester tester,
    FakeGoalsRepository metas, [
    FakeProgressRepository? progreso,
  ]) async {
    tester.view
      ..physicalSize = const Size(390, 1300)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(tester, metas, progress: progreso);
  }

  Finder texto(String t) => find.text(t);

  Future<void> tocar(WidgetTester tester, Finder destino) async {
    await tester.ensureVisible(destino);
    await tester.tap(destino);
    await tester.pumpAndSettle();
  }

  Future<void> irAPlanta(WidgetTester tester) async {
    await tocar(tester, texto('Tu mes'));
    await tocar(tester, find.textContaining('Tu planta'));
  }

  Future<void> irADetalle(WidgetTester tester) =>
      tocar(tester, find.byTooltip('Ver «Leer»'));

  testWidgets(
    'rf18.4 un logro se celebra una sola vez y se cierra con un toque',
    (tester) async {
      await abrir(tester, leer(6));
      expect(texto('¡7 días!'), findsNothing);
      await tocar(tester, texto('Leer'));
      expect(texto('¡7 días!'), findsOneWidget);
      expect(texto('Mira cómo crece tu planta.'), findsOneWidget);
      expect(texto('Tu premio'), findsNothing);
      await tocar(tester, texto('Seguir'));
      expect(texto('¡7 días!'), findsNothing);

      // Corregir el día y volver a marcarlo no la repite (S-63).
      await tocar(tester, texto('Leer'));
      await tocar(tester, texto('Leer'));
      expect(texto('¡7 días!'), findsNothing);
      expect(texto('Hoy'), findsWidgets);
    },
  );

  testWidgets('rf18.4 la celebración también se cierra con «atrás»', (
    tester,
  ) async {
    await abrir(tester, leer(6));
    await tocar(tester, texto('Leer'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(texto('¡7 días!'), findsNothing);
    await irADetalle(tester);
    expect(texto('¡7 días!'), findsNothing);
  });

  testWidgets('rf18.5 al llegar recuerda el premio, y se marca disfrutado', (
    tester,
  ) async {
    final metas = leer(29);
    final progreso = FakeProgressRepository(
      metas,
      rewards: [premio('Un libro nuevo', logro: 30)],
    );
    await abrir(tester, metas, progreso);
    await tocar(tester, texto('Leer'));
    expect(texto('¡30 días!'), findsOneWidget);
    expect(texto('Un libro nuevo'), findsOneWidget);
    await tocar(tester, texto('Ver mi planta'));
    expect(texto('Planta joven'), findsOneWidget);
    await tocar(tester, texto('Ya lo disfruté'));
    expect(texto('Disfrutado'), findsOneWidget);
    expect(progreso.rewards.single.enjoyedOn, hoy);

    // Vuelve a Hoy, y no a la celebración.
    await tocar(tester, find.byType(BackButton));
    expect(texto('¡30 días!'), findsNothing);
    expect(texto('1 de 1'), findsOneWidget);
  });

  testWidgets('rf18.5 escribir, cambiar y quitar el premio de un logro', (
    tester,
  ) async {
    final metas = leer(10);
    final progreso = FakeProgressRepository(metas);
    await abrir(tester, metas, progreso);
    await irAPlanta(tester);
    await tocar(tester, texto('Agregar un premio'));
    await tocar(tester, texto('Guardar'));
    expect(texto('Escribe tu premio.'), findsOneWidget);

    // El de 7 ya se alcanzó: se elige entre 30 y 100.
    expect(texto('días cumplidos'), findsNWidgets(2));
    await tocar(tester, texto('100').last);
    await tester.enterText(find.byType(TextField), 'Un viaje');
    await tocar(tester, texto('Guardar'));
    expect(texto('A los 100 días: Un viaje'), findsOneWidget);

    await tocar(tester, find.byTooltip('Cambiar el premio: Un viaje'));
    await tester.enterText(find.byType(TextField), 'Una tarde libre');
    progreso.nextFailure = GoalFailure.storage;
    await tocar(tester, texto('Guardar'));
    expect(texto('No pudimos guardarlo. Inténtalo otra vez.'), findsOneWidget);
    await tocar(tester, texto('Guardar'));
    expect(texto('A los 100 días: Una tarde libre'), findsOneWidget);

    await tocar(tester, find.byTooltip('Cambiar el premio: Una tarde libre'));
    await tocar(tester, texto('Quitar el premio'));
    expect(progreso.rewards, isEmpty);
    expect(find.textContaining('Una tarde libre'), findsNothing);
  });

  testWidgets('rf18.6 lo que falta dice cuánto queda, sin regañar', (
    tester,
  ) async {
    final metas = leer(10);
    await abrir(tester, metas);
    await tocar(tester, texto('Tu mes'));
    expect(texto('10 días cumplidos · 1 logro'), findsOneWidget);
    await tocar(tester, texto('Tu planta ya tiene hojas'));
    expect(texto('Hojas'), findsOneWidget);
    expect(texto('En 20 días más será una planta joven'), findsOneWidget);
    expect(texto('Faltan 20'), findsOneWidget);
    expect(texto('Faltan 90'), findsOneWidget);
    // Hoy no se cumplió nada, y Sol sigue contento (RF-18.2).
    expect(tester.widget<SolScene>(find.byType(SolScene)).mood, SolMood.happy);
  });

  testWidgets('rf18.7 la etapa y los logros se leen con lector de pantalla', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await abrir(tester, leer(10));
    await irAPlanta(tester);
    expect(find.bySemanticsLabel('Logro de 7 días, conseguido'), findsOne);
    expect(find.bySemanticsLabel('Logro de 30 días, faltan 20 días'), findsOne);
    expect(find.bySemanticsLabel('Hojas'), findsOne);
    handle.dispose();
  });

  testWidgets('rf18.1 los días de metas eliminadas siguen en la planta', (
    tester,
  ) async {
    final metas = FakeGoalsRepository([
      TrackedGoal(goalOf(createdOn: hoy.toString()), const {}),
    ]);
    await abrir(tester, metas, FakeProgressRepository(metas, purgedDays: 600));
    await irAPlanta(tester);
    expect(texto('Gran árbol'), findsOneWidget);
    expect(texto('Llegó a lo más alto, y lo hiciste tú'), findsOneWidget);
    final planta =
        tester
                .widget<CustomPaint>(
                  find.byWidgetPredicate(
                    (w) => w is CustomPaint && w.painter is PlantPainter,
                  ),
                )
                .painter!
            as PlantPainter;
    expect(planta.stage, PlantStage.greatTree);
  });

  testWidgets('s64 los logros que ya había se cuentan en un solo mensaje', (
    tester,
  ) async {
    final metas = leer(35);
    final progreso = FakeProgressRepository(metas, previousAchievements: true);
    await abrir(tester, metas, progreso);
    expect(texto('Seguir'), findsNothing);
    expect(
      find.textContaining('Con lo que ya cumpliste tienes 2 logros'),
      findsOneWidget,
    );
    await tocar(tester, texto('Ver mi planta'));
    expect(texto('Tus logros'), findsOneWidget);
    await tocar(tester, find.byType(BackButton));
    expect(find.textContaining('Con lo que ya cumpliste'), findsNothing);
    expect(progreso.previousAchievements, isFalse);
  });

  testWidgets('rf19.1 rf19.3 empezar un reto y verlo en Hoy y en el detalle', (
    tester,
  ) async {
    final metas = leer(3);
    final progreso = FakeProgressRepository(metas);
    await abrir(tester, metas, progreso);
    await irADetalle(tester);
    await tocar(tester, texto('Empezar un reto'));
    await tocar(tester, texto('30').last);
    await tester.enterText(find.byType(TextField), 'Desayuno especial');
    await tocar(tester, texto('Empezar'));
    expect(texto('Reto de 30 días'), findsOneWidget);
    // Lo anterior al reto no cuenta (S-91).
    expect(texto('0 de 30'), findsOneWidget);
    expect(texto('Premio: Desayuno especial'), findsOneWidget);
    expect(texto('Empezar un reto'), findsNothing);
    expect(progreso.challenges.single.startedOn, hoy);

    await tocar(tester, find.byType(BackButton));
    expect(texto('Reto: 0 de 30'), findsOneWidget);
    await tocar(tester, texto('Leer'));
    expect(texto('Reto: 1 de 30'), findsOneWidget);
  });

  testWidgets('rf19.4 un reto se deja cuando se quiera, sin regaño', (
    tester,
  ) async {
    final metas = leer(12);
    final progreso = FakeProgressRepository(
      metas,
      challenges: [reto()],
      rewards: [premio('Cine', reto: 'reto-1')],
    );
    await abrir(tester, metas, progreso);
    await irADetalle(tester);
    expect(texto('12 de 21'), findsOneWidget);
    await tocar(tester, find.byTooltip('Opciones del reto'));
    await tocar(tester, texto('Dejar el reto'));
    await tocar(tester, texto('Ahora no'));
    expect(texto('12 de 21'), findsOneWidget);

    await tocar(tester, find.byTooltip('Opciones del reto'));
    await tocar(tester, texto('Dejar el reto'));
    await tocar(tester, texto('Dejar el reto'));
    expect(
      texto('Listo. Puedes volver a intentarlo cuando quieras.'),
      findsOneWidget,
    );
    expect(texto('Empezar un reto'), findsOneWidget);
    expect(progreso.challenges.single.ending, ChallengeEnding.left);
  });

  testWidgets('rf18.5 el premio de un reto se puede cambiar', (tester) async {
    final metas = leer(12);
    final progreso = FakeProgressRepository(metas, challenges: [reto()]);
    await abrir(tester, metas, progreso);
    await irADetalle(tester);
    await tocar(tester, find.byTooltip('Opciones del reto'));
    await tocar(tester, texto('Agregar un premio'));
    await tester.enterText(find.byType(TextField), 'Cine');
    await tocar(tester, texto('Guardar'));
    expect(texto('Premio: Cine'), findsOneWidget);
    expect(progreso.rewards.single.challengeId, 'reto-1');
  });

  testWidgets('rf19.5 al terminarlo se celebra y se ofrece otro', (
    tester,
  ) async {
    final metas = leer(20);
    final progreso = FakeProgressRepository(
      metas,
      challenges: [reto()],
      rewards: [premio('Cine', reto: 'reto-1')],
    );
    await abrir(tester, metas, progreso);
    await tocar(tester, texto('Leer'));
    expect(texto('¡Reto cumplido!'), findsOneWidget);
    expect(texto('Cine'), findsOneWidget);
    expect(progreso.challenges.single.ending, ChallengeEnding.finished);
    await tocar(tester, texto('Empezar otro reto'));
    await tocar(tester, texto('Empezar'));
    expect(texto('¡Reto cumplido!'), findsNothing);
    expect(progreso.challenges.last.isActive, isTrue);
    expect(texto('Reto: 1 de 21'), findsOneWidget);
  });

  testWidgets('rf19.5 un logro y un reto a la vez se celebran uno tras otro', (
    tester,
  ) async {
    final metas = leer(29);
    final progreso = FakeProgressRepository(
      metas,
      challenges: [reto(dias: 30, desde: '2026-11-20')],
    );
    await abrir(tester, metas, progreso);
    await tocar(tester, texto('Leer'));
    expect(texto('¡30 días!'), findsOneWidget);
    await tocar(tester, texto('Seguir'));
    expect(texto('¡Reto cumplido!'), findsOneWidget);
    await tocar(tester, texto('Seguir sin reto'));
    expect(texto('¡Reto cumplido!'), findsNothing);
    expect(texto('1 de 1'), findsOneWidget);
  });
}

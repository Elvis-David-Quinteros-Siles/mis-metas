import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/planner/domain/planner.dart';
import 'package:mismetas/features/planner/domain/planner_repository.dart';
import 'package:mismetas/features/planner/domain/planner_use_cases.dart';

import '../../support/fake_planner.dart';
import '../../support/goals.dart';

void main() {
  late FakePlanner guardado;
  late PlannerUseCases planes;
  var siguiente = 0;
  final ahora = DateTime(2027, 1, 6, 21);
  final hoy = d('2027-01-06');

  setUp(() {
    siguiente = 0;
    guardado = FakePlanner();
    planes = PlannerUseCases(guardado, () => 'id-${siguiente++}', () => ahora);
  });

  TrackedProject meta() => guardado.planner.projects.single;
  List<String> pasos() => [for (final s in meta().steps) s.text];
  PlannerFailure error(Result<Object?, PlannerFailure> r) =>
      (r as Err<Object?, PlannerFailure>).failure;
  Future<void> bien(Future<Result<Object?, PlannerFailure>> r) async =>
      expect(await r, isA<Ok<Object?, PlannerFailure>>());

  Future<void> crear([List<String> textos = const ['a', 'b', 'c']]) =>
      bien(planes.createProject(const ProjectDraft(name: 'Mudarme'), textos));

  List<StepDraft> borrador() => [
    for (final s in meta().steps) StepDraft(s.text, id: s.id),
  ];

  /// Lleva el paso del lugar [desde] al lugar [hasta].
  Future<Result<void, PlannerFailure>> ordenar(int desde, int hasta) {
    final pasos = borrador();
    pasos.insert(hasta, pasos.removeAt(desde));
    return planes.reviseProject(
      meta(),
      ProjectDraft.of(meta().project),
      pasos,
      removed: const {},
    );
  }

  group('metas grandes', () {
    test('rf30.1 se crea con sus pasos, todo junto', () async {
      await bien(
        planes.createProject(
          ProjectDraft(
            name: ' Mudarme ',
            why: ' ',
            areaId: 'casa',
            dueOn: hoy.addDays(60),
          ),
          [' Buscar piso ', '', 'Embalar'],
        ),
      );
      expect(guardado.saved.single, hasLength(3));
      expect(meta().project.name, 'Mudarme');
      expect(meta().project.why, isNull);
      expect(meta().project.areaId, 'casa');
      expect(pasos(), ['Buscar piso', 'Embalar']);
    });

    test('rf30.1 los datos tienen límites', () async {
      Future<PlannerFailure> alCrear(
        ProjectDraft datos, [
        List<String> textos = const ['a'],
      ]) async => error(await planes.createProject(datos, textos));
      expect(
        await alCrear(const ProjectDraft(name: ' ')),
        PlannerFailure.textRequired,
      );
      expect(
        await alCrear(ProjectDraft(name: 'a' * 121)),
        PlannerFailure.textTooLong,
      );
      expect(
        await alCrear(ProjectDraft(name: 'a', why: 'a' * 301)),
        PlannerFailure.whyTooLong,
      );
      const bueno = ProjectDraft(name: 'a');
      expect(await alCrear(bueno, [' ']), PlannerFailure.stepRequired);
      expect(
        await alCrear(bueno, List.filled(31, 'a')),
        PlannerFailure.tooManySteps,
      );
      expect(await alCrear(bueno, ['a' * 121]), PlannerFailure.textTooLong);
      expect(guardado.saved, isEmpty);
    });

    test('rf30.2 los pasos se agregan, editan y eliminan', () async {
      await crear(['a']);
      await bien(planes.addStep(meta(), ' b ', plannedOn: hoy));
      expect(meta().steps.last.plannedOn, hoy);
      await bien(planes.editStep(meta().steps.last, 'B'));
      expect(pasos(), ['a', 'B']);
      expect(meta().steps.last.plannedOn, isNull);
      expect(
        error(await planes.editStep(meta().steps.last, '')),
        PlannerFailure.textRequired,
      );
      await bien(planes.removeStep(meta(), meta().steps.first));
      expect(pasos(), ['B']);
      expect(
        error(await planes.removeStep(meta(), meta().steps.single)),
        PlannerFailure.stepRequired,
      );
    });

    test('s122 con 30 pasos no se agregan más', () async {
      await crear(List.filled(30, 'a'));
      expect(
        error(await planes.addStep(meta(), 'b')),
        PlannerFailure.tooManySteps,
      );
    });

    test('s134 mover un paso cambia solo ese', () async {
      await crear(['a', 'b', 'c', 'd']);
      Future<void> mover(int desde, int hasta) async {
        guardado.saved.clear();
        await bien(ordenar(desde, hasta));
      }

      await mover(3, 0);
      expect(pasos(), ['d', 'a', 'b', 'c']);
      expect(guardado.saved.single, hasLength(1));
      await mover(0, 2);
      expect(pasos(), ['a', 'b', 'd', 'c']);
      expect(guardado.saved.single, hasLength(1));
      await mover(0, 3);
      expect(pasos(), ['b', 'd', 'c', 'a']);
      await mover(1, 1);
      expect(guardado.saved, isEmpty);
    });

    test('rf30.2 el nombre y los pasos se cambian de una vez', () async {
      await crear(['a', 'b', 'c']);
      final [a, b, c] = borrador();
      await bien(planes.markStep(meta(), meta().steps[1], done: true));
      guardado.saved.clear();
      await bien(
        planes.reviseProject(
          meta(),
          const ProjectDraft(name: 'Otra casa'),
          [c, const StepDraft(' d '), const StepDraft(' '), b.withText('B')],
          removed: {a.id!},
        ),
      );
      expect(meta().project.name, 'Otra casa');
      expect(pasos(), ['c', 'd', 'B']);
      expect(meta().steps.last.doneOn, hoy);
      expect(guardado.saved, hasLength(1));
    });

    test('rf30.2 al cambiarla le queda al menos un paso', () async {
      await crear(['a']);
      final [a] = borrador();
      Future<PlannerFailure> alCambiar(
        List<StepDraft> pasos, [
        Set<String> quitados = const {},
      ]) async => error(
        await planes.reviseProject(
          meta(),
          const ProjectDraft(name: 'a'),
          pasos,
          removed: quitados,
        ),
      );
      expect(await alCambiar([], {a.id!}), PlannerFailure.stepRequired);
      expect(await alCambiar([a.withText('')]), PlannerFailure.stepRequired);
      expect(
        await alCambiar([a, ...List.filled(30, const StepDraft('x'))]),
        PlannerFailure.tooManySteps,
      );
      expect(pasos(), ['a']);
    });

    test('rf30.2 lo que llegó de otro teléfono no se pierde', () async {
      await crear(['a', 'b']);
      final vistos = borrador();
      await bien(planes.addStep(meta(), 'c'));
      await bien(planes.removeStep(meta(), meta().steps.first));
      await bien(
        planes.reviseProject(
          meta(),
          const ProjectDraft(name: 'a'),
          vistos,
          removed: const {},
        ),
      );
      expect(pasos(), ['b', 'c']);
    });

    test('s133 agregar un paso al cambiarla la reabre', () async {
      await crear(['a']);
      await bien(planes.markStep(meta(), meta().steps.single, done: true));
      await bien(planes.finish(meta()));
      await bien(
        planes.reviseProject(meta(), const ProjectDraft(name: 'a'), [
          ...borrador(),
        ], removed: const {}),
      );
      expect(meta().project.isFinished, isTrue);
      await bien(
        planes.reviseProject(meta(), const ProjectDraft(name: 'a'), [
          ...borrador(),
          const StepDraft('b'),
        ], removed: const {}),
      );
      expect(meta().project.isFinished, isFalse);
    });

    test('s134 sin espacio entre dos pasos, se vuelve a repartir', () async {
      await crear(['a', 'b', 'c']);
      for (var i = 0; i < 40; i++) {
        // El último pasa siempre al medio.
        final esperado = [pasos()[0], pasos()[2], pasos()[1]];
        await bien(ordenar(2, 1));
        expect(pasos(), esperado);
      }
      expect({for (final s in meta().steps) s.position}, hasLength(3));
    });

    test(
      'rf30.5 se termina con todo hecho, y se puede volver a abrir',
      () async {
        await crear(['a', 'b']);
        await bien(planes.markStep(meta(), meta().steps[0], done: true));
        expect(error(await planes.finish(meta())), PlannerFailure.stepsLeft);
        await bien(planes.markStep(meta(), meta().steps[1], done: true));
        expect(meta().steps.last.doneOn, hoy);
        expect(meta().isReady, isTrue);
        await bien(planes.finish(meta()));
        expect(meta().project.finishedOn, hoy);

        await bien(planes.addStep(meta(), 'c'));
        expect(meta().project.isFinished, isFalse);
        expect(guardado.saved.last, hasLength(2));
        await bien(planes.markStep(meta(), meta().steps[2], done: true));
        await bien(planes.finish(meta()));
        await bien(planes.markStep(meta(), meta().steps[0], done: false));
        expect(meta().project.isFinished, isFalse);
        expect(meta().next!.text, 'a');
      },
    );

    test('rf30.4 la fecha final se cambia o se quita', () async {
      await crear();
      ProjectDraft datos(LocalDate? fecha) =>
          ProjectDraft.of(meta().project).withDueOn(fecha);
      await bien(planes.editProject(meta().project, datos(hoy)));
      expect(meta().project.dueOn, hoy);
      await bien(planes.editProject(meta().project, datos(null)));
      expect(meta().project.dueOn, isNull);
      expect(meta().project.name, 'Mudarme');
      await bien(planes.removeProject(meta().project));
      expect(guardado.planner.projects, isEmpty);
    });
  });

  group('tareas', () {
    test('rf31.1 con fecha o para algún día, hasta 120 caracteres', () async {
      await bien(planes.addTask(' Pagar la luz ', plannedOn: hoy));
      await bien(planes.addTask('Ordenar'));
      expect(guardado.planner.tasks.map((t) => (t.text, t.plannedOn)), [
        ('Pagar la luz', hoy),
        ('Ordenar', null),
      ]);
      expect(error(await planes.addTask(' ')), PlannerFailure.textRequired);
      expect(
        error(await planes.addTask('a' * 121)),
        PlannerFailure.textTooLong,
      );
      // Un emoji cuenta como un carácter, igual que en el servidor.
      await bien(planes.addTask('🌻' * 120));
    });

    test('rf31 se marca, se desmarca, se edita y se elimina', () async {
      await bien(planes.addTask('Pagar'));
      Task tarea() => guardado.planner.tasks.single;
      await bien(planes.markTask(tarea(), done: true));
      expect(tarea().doneOn, hoy);
      await bien(planes.editTask(tarea(), 'Pagar la luz', plannedOn: hoy));
      expect(tarea().doneOn, hoy);
      expect(tarea().plannedOn, hoy);
      await bien(planes.markTask(tarea(), done: false));
      expect(tarea().isDone, isFalse);
      await bien(planes.removeTask(tarea()));
      expect(guardado.planner.tasks, isEmpty);
    });
  });

  test('rf31.4 una fecha especial lleva nombre de hasta 60', () async {
    DateDraft datos(String nombre, [int? antes]) =>
        DateDraft(name: nombre, date: hoy, yearly: true, remindBefore: antes);
    await bien(planes.addDate(datos(' Mamá ', 7)));
    SpecialDate fecha() => guardado.planner.dates.single;
    expect((fecha().name, fecha().remindBefore), ('Mamá', 7));
    await bien(planes.editDate(fecha(), datos('Papá')));
    expect((fecha().name, fecha().remindBefore), ('Papá', null));
    expect(error(await planes.addDate(datos(''))), PlannerFailure.textRequired);
    expect(
      error(await planes.addDate(datos('a' * 61))),
      PlannerFailure.textTooLong,
    );
    await bien(planes.removeDate(fecha()));
    expect(guardado.planner.dates, isEmpty);
  });

  test('rf31.6 se eligen hasta 3, sin repetir', () async {
    final maniana = hoy.addDays(1);
    await bien(planes.choose(maniana, ['a', 'b', 'a', 'c']));
    expect(guardado.planner.focusOn(maniana), ['a', 'b', 'c']);
    expect(
      error(await planes.choose(maniana, ['a', 'b', 'c', 'd'])),
      PlannerFailure.tooManyChosen,
    );
    await bien(planes.choose(maniana, const []));
    expect(guardado.planner.focusOn(maniana), isEmpty);
  });

  test('un fallo al guardar se avisa', () async {
    guardado.fails = true;
    expect(error(await planes.addTask('a')), PlannerFailure.storage);
  });
}

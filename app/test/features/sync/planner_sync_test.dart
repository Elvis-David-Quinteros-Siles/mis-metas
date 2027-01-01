import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/planner/domain/planner.dart';
import 'package:mismetas/features/planner/domain/planner_repository.dart';
import 'package:mismetas/features/planner/domain/planner_use_cases.dart';
import 'package:mismetas/features/sync/domain/sync_repository.dart';

import '../../support/fake_server.dart';
import '../../support/goals.dart';
import '../../support/phone.dart';

/// RF-30 y RF-31: lo planeado en un teléfono, y entre dos.
void main() {
  late FakeServer servidor;
  late Phone uno;
  late Phone dos;
  final ahora = DateTime(2027, 1, 6, 21);
  final maniana = d('2027-01-07');

  setUp(() async {
    servidor = FakeServer(() => ahora);
    uno = Phone.of(servidor, () => ahora);
    dos = Phone.of(servidor, () => ahora);
    await uno.local.saveOwner('ana');
    await dos.local.saveOwner('ana');
  });
  tearDown(() async {
    await uno.close();
    await dos.close();
  });

  Future<void> sincronizar(List<Phone> telefonos) async {
    for (final telefono in telefonos) {
      expect(await telefono.sync.run(), isA<Ok<void, SyncFailure>>());
    }
  }

  Future<void> bien(Future<Result<Object?, PlannerFailure>> r) async =>
      expect(await r, isA<Ok<Object?, PlannerFailure>>());
  Future<Planner> plan(Phone t) => t.planner.watch().first;
  Future<TrackedProject> meta(Phone t) async => (await plan(t)).projects.single;
  Future<List<String>> pasos(Phone t) async => [
    for (final s in (await meta(t)).steps) s.text,
  ];
  Future<void> mudanza([List<String> textos = const ['a', 'b', 'c']]) => bien(
    uno.planner.createProject(const ProjectDraft(name: 'Mudarme'), textos),
  );

  Future<void> mover(Phone t, int desde, int hasta) async {
    final actual = await meta(t);
    final pasos = [for (final s in actual.steps) StepDraft(s.text, id: s.id)];
    pasos.insert(hasta, pasos.removeAt(desde));
    await bien(
      t.planner.reviseProject(
        actual,
        ProjectDraft.of(actual.project),
        pasos,
        removed: const {},
      ),
    );
  }

  Map<String, dynamic> rechazo(String operacion, String que) => {
    'data': {
      operacion: {
        que: null,
        'errors': [
          {'code': 'VALIDATION'},
        ],
      },
    },
  };

  test('rf12 todo llega igual al otro teléfono', () async {
    await bien(
      uno.planner.createProject(
        ProjectDraft(name: 'Mudarme', why: 'Más luz', dueOn: maniana),
        ['Embalar', 'Llamar'],
      ),
    );
    await bien(uno.planner.addTask('Pagar', plannedOn: maniana));
    await bien(uno.planner.addTask('Ordenar'));
    await bien(
      uno.planner.addDate(
        DateDraft(
          name: 'Mamá',
          date: d('1960-02-29'),
          yearly: true,
          remindBefore: 7,
        ),
      ),
    );
    final tarea = (await plan(uno)).tasks.first;
    await bien(uno.planner.choose(maniana, [tarea.id]));
    await bien(uno.planner.markTask(tarea, done: true));
    final esperado = await plan(uno);
    expect(esperado.tasks, hasLength(2));
    expect(esperado.focusOn(maniana), [tarea.id]);
    await sincronizar([uno, dos]);
    expect(await plan(dos), esperado);
    expect(await plan(uno), esperado);
    expect(await uno.queue, isEmpty);
  });

  test('s134 dos teléfonos ordenan pasos sin perder lo marcado', () async {
    await mudanza();
    await sincronizar([uno, dos]);
    await bien(
      uno.planner.markStep(
        await meta(uno),
        (await meta(uno)).steps.first,
        done: true,
      ),
    );
    await mover(dos, 2, 0);
    await sincronizar([uno, dos, uno]);
    expect(await pasos(uno), ['c', 'a', 'b']);
    expect(await meta(dos), await meta(uno));
    expect((await meta(dos)).done, 1);
    // Los dos mueven a la vez: cada uno el suyo.
    await mover(uno, 0, 2);
    await mover(dos, 1, 0);
    await sincronizar([uno, dos, uno]);
    expect(await pasos(uno), await pasos(dos));
    expect((await pasos(uno)).toSet(), {'a', 'b', 'c'});
  });

  test('rf30.2 lo cambiado de una vez llega junto al otro teléfono', () async {
    await mudanza();
    await sincronizar([uno, dos]);
    final actual = await meta(uno);
    final [a, b, c] = actual.steps;
    await bien(
      uno.planner.reviseProject(
        actual,
        const ProjectDraft(name: 'Otra casa'),
        [
          StepDraft('C', id: c.id),
          const StepDraft('d'),
          StepDraft(a.text, id: a.id),
        ],
        removed: {b.id},
      ),
    );
    await sincronizar([uno, dos]);
    expect(await pasos(dos), ['C', 'd', 'a']);
    expect((await meta(dos)).project.name, 'Otra casa');
    expect(await meta(dos), await meta(uno));
  });

  test('vale el cambio de este teléfono que falta enviar', () async {
    await bien(uno.planner.addTask('Pagar'));
    await sincronizar([uno, dos]);
    final tarea = (await plan(uno)).tasks.single;
    await bien(dos.planner.editTask(tarea, 'Pagar el agua'));
    await sincronizar([dos]);
    await bien(uno.planner.editTask(tarea, 'Pagar la luz'));
    expect(await uno.repository.receive(), isA<Ok<bool, SyncFailure>>());
    expect((await plan(uno)).tasks.single.text, 'Pagar la luz');
    await sincronizar([uno, dos]);
    expect((await plan(dos)).tasks.single.text, 'Pagar la luz');
  });

  group('s133 eliminar una meta grande', () {
    test('quita sus pasos en los dos teléfonos', () async {
      await mudanza();
      await sincronizar([uno, dos]);
      await bien(uno.planner.removeProject((await meta(uno)).project));
      expect((await plan(uno)).projects, isEmpty);
      await sincronizar([uno, dos]);
      expect((await plan(dos)).projects, isEmpty);
      for (final telefono in [uno, dos]) {
        final textos = await telefono.db.select(telefono.db.projectSteps).get();
        expect(textos.map((p) => p.content), everyElement(isEmpty));
      }
    });

    test('lo que el otro cambió sin internet no la devuelve', () async {
      await mudanza();
      await sincronizar([uno, dos]);
      final antes = await meta(dos);
      await bien(uno.planner.removeProject(antes.project));
      await sincronizar([uno]);
      await bien(
        dos.planner.editProject(
          antes.project,
          const ProjectDraft(name: 'Otra casa'),
        ),
      );
      await bien(dos.planner.markStep(antes, antes.steps.first, done: true));
      await bien(dos.planner.addStep(antes, 'd'));
      // También si primero se entera de que ya no está.
      expect(await dos.repository.receive(), isA<Ok<bool, SyncFailure>>());
      await sincronizar([dos, uno]);
      for (final telefono in [uno, dos]) {
        expect((await plan(telefono)).projects, isEmpty);
        expect(await telefono.queue, isEmpty);
      }
    });
  });

  test('rf12.1 los pasos esperan a su meta grande', () async {
    servidor.forced['saveProject'] = rechazo('saveProject', 'project');
    await mudanza();
    await bien(uno.planner.addTask('Pagar'));
    await sincronizar([uno]);
    // Solo espera lo de esa meta grande.
    expect(servidor.projectSteps, isEmpty);
    expect(servidor.tasks, hasLength(1));
    servidor.forced.clear();
    await uno.repository.retryRejected();
    await sincronizar([uno, dos]);
    expect(await pasos(dos), ['a', 'b', 'c']);
  });

  test('rf12.1 al descartar una meta grande se van sus pasos', () async {
    servidor.forced['saveProject'] = rechazo('saveProject', 'project');
    await mudanza();
    await sincronizar([uno]);
    await uno.repository.discardRejected();
    await sincronizar([uno]);
    expect((await plan(uno)).projects, isEmpty);
    expect(await uno.queue, isEmpty);
  });

  test('rf12.1 al descartar un cambio vuelve lo que tiene la cuenta', () async {
    await mudanza();
    await bien(uno.planner.addTask('Pagar'));
    await sincronizar([uno]);
    final antes = await plan(uno);
    servidor.forced
      ..['saveTask'] = rechazo('saveTask', 'task')
      ..['saveProject'] = rechazo('saveProject', 'project');
    await bien(uno.planner.editTask(antes.tasks.single, 'Otra'));
    await bien(
      uno.planner.editProject(
        antes.projects.single.project,
        const ProjectDraft(name: 'Otra'),
      ),
    );
    await bien(uno.planner.addStep(await meta(uno), 'd'));
    await sincronizar([uno]);
    await uno.repository.discardRejected();
    servidor.forced.clear();
    await sincronizar([uno]);
    final despues = await plan(uno);
    expect(despues.tasks, antes.tasks);
    expect(despues.projects.single.project, antes.projects.single.project);
    // El paso nuevo sí era válido, y su meta grande está en la cuenta.
    expect(await pasos(uno), ['a', 'b', 'c', 'd']);
  });

  test('rf25 una meta grande espera a su área', () async {
    servidor.forced['saveArea'] = rechazo('saveArea', 'area');
    await uno.areas.create('Casa nueva', 4);
    final area = (await uno.areas.watch().first).last;
    await bien(
      uno.planner.createProject(
        ProjectDraft(name: 'Mudarme', areaId: area.id),
        ['a'],
      ),
    );
    await sincronizar([uno]);
    expect(servidor.projects, isEmpty);
    await uno.repository.discardRejected();
    await sincronizar([uno, dos]);
    expect((await meta(dos)).project.areaId, isNull);
    expect(await pasos(dos), ['a']);
  });

  test('rf12 una respuesta perdida no repite el cambio', () async {
    await mudanza(['a']);
    servidor.loseNextAnswer = true;
    expect(await uno.sync.run(), isA<Err<void, SyncFailure>>());
    await sincronizar([uno, dos]);
    expect(await pasos(dos), ['a']);
    expect(servidor.projects, hasLength(1));
  });

  test('rf01.6 cerrar la sesión borra lo planeado', () async {
    await mudanza();
    await bien(uno.planner.addTask('Pagar'));
    await bien(
      uno.planner.addDate(DateDraft(name: 'a', date: maniana, yearly: false)),
    );
    await bien(uno.planner.choose(maniana, ['a']));
    await uno.local.clear();
    expect(await plan(uno), Planner.of(const []));
  });
}

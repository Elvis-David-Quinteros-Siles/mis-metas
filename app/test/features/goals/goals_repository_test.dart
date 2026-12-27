import 'dart:convert';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/core/database/app_database.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/data/goals_repository_impl.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';

import '../../support/goals.dart';

void main() {
  late AppDatabase db;
  late GoalUseCases metas;
  late DateTime ahora;
  var siguiente = 0;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    ahora = DateTime(2026, 12, 25, 10);
    siguiente = 0;
    String nuevoId() => 'id-${++siguiente}';
    metas = GoalUseCases(
      GoalsRepositoryImpl(db, nuevoId, () => ahora),
      nuevoId,
      () => ahora,
    );
  });
  tearDown(() => db.close());

  const datos = GoalDraft(
    text: '  Leer  ',
    days: {1, 3, 5},
    dayPart: DayPart.night,
    cue: 'La cena',
  );

  Future<Goal> crear([GoalDraft borrador = datos]) async =>
      (await metas.create(borrador) as Ok<Goal, GoalFailure>).value;

  Future<List<PendingOperationRow>> cola() => (db.select(
    db.pendingOperations,
  )..orderBy([(o) => OrderingTerm(expression: o.sequence)])).get();

  Map<String, dynamic> cuerpo(PendingOperationRow fila) =>
      jsonDecode(fila.payload) as Map<String, dynamic>;

  test('rf03 crear guarda la meta y su operación', () async {
    final creada = await crear();
    final guardada = (await metas.watchGoals().first).single;
    expect(guardada.goal, creada);
    expect(guardada.goal.details.text, 'Leer');
    expect(guardada.goal.createdOn, d('2026-12-25'));

    final operacion = (await cola()).single;
    expect(operacion.type, 'createGoal');
    expect(operacion.entityId, creada.id);
    expect(cuerpo(operacion), {
      'id': creada.id,
      'text': 'Leer',
      'days': ['MON', 'WED', 'FRI'],
      'effectiveFrom': '2026-12-25',
      'dayPart': 'NIGHT',
      'cue': 'La cena',
      'why': null,
      'minimalVersion': null,
    });
  });

  test('rf03 los datos no válidos no se guardan', () async {
    Future<GoalFailure> error(GoalDraft borrador) async =>
        (await metas.create(borrador) as Err<Goal, GoalFailure>).failure;

    expect(await error(const GoalDraft(text: '   ')), GoalFailure.textRequired);
    expect(await error(GoalDraft(text: 'a' * 121)), GoalFailure.textTooLong);
    expect(
      await error(const GoalDraft(text: 'a', days: {})),
      GoalFailure.noDays,
    );
    expect(
      await error(GoalDraft(text: 'a', cue: 'a' * 121)),
      GoalFailure.cueTooLong,
    );
    expect(
      await error(GoalDraft(text: 'a', why: 'a' * 301)),
      GoalFailure.whyTooLong,
    );
    expect(
      await error(GoalDraft(text: 'a', minimalVersion: 'a' * 121)),
      GoalFailure.minimalVersionTooLong,
    );
    expect(await metas.watchGoals().first, isEmpty);
    expect(await cola(), isEmpty);
  });

  test(
    'rf03 un emoji cuenta como un carácter, igual que el servidor',
    () async {
      expect(
        await metas.create(GoalDraft(text: '🌱' * 120)),
        isA<Ok<Goal, GoalFailure>>(),
      );
    },
  );

  test('rf03 editar encola solo lo que cambió', () async {
    final creada = await crear();
    await metas.edit(
      creada.id,
      const GoalDraft(
        text: 'Leer más',
        days: {1, 3, 5},
        dayPart: DayPart.night,
        cue: ' ',
      ),
    );
    final operacion = (await cola()).last;
    expect(operacion.type, 'updateGoal');
    expect(cuerpo(operacion), {
      'id': creada.id,
      'baseRevision': 0,
      'text': 'Leer más',
      'cue': null,
    });
  });

  test('rf03.5 cambiar los días vale desde hoy', () async {
    final creada = await crear();
    ahora = DateTime(2026, 12, 28, 9);
    await metas.edit(
      creada.id,
      const GoalDraft(
        text: 'Leer',
        days: {7},
        dayPart: DayPart.night,
        cue: 'La cena',
      ),
    );
    expect(cuerpo((await cola()).last), {
      'id': creada.id,
      'baseRevision': 0,
      'days': ['SUN'],
      'effectiveFrom': '2026-12-28',
    });
    final goal = (await metas.watchGoals().first).single.goal;
    expect(goal.isScheduledOn(d('2026-12-25')), isTrue);
    expect(goal.isScheduledOn(d('2026-12-28')), isFalse);
  });

  test('rf12 guardar sin cambios no encola nada', () async {
    final creada = await crear();
    await metas.edit(creada.id, datos);
    expect(await cola(), hasLength(1));
  });

  test('rf04.2 marcar y desmarcar conserva un solo registro', () async {
    final creada = await crear();
    final hoy = d('2026-12-25');
    await metas.toggle(creada.id, hoy);
    expect((await metas.watchGoals().first).single.statuses, {
      hoy: CheckInStatus.done,
    });
    await metas.toggle(creada.id, hoy);
    expect((await metas.watchGoals().first).single.statuses, {
      hoy: CheckInStatus.none,
    });

    final operaciones = (await cola()).skip(1).toList();
    expect(operaciones.map((o) => o.type), everyElement('recordCheckIn'));
    expect(cuerpo(operaciones[0])['status'], 'DONE');
    expect(cuerpo(operaciones[1]), {
      'id': cuerpo(operaciones[0])['id'],
      'goalId': creada.id,
      'localDate': '2026-12-25',
      'status': 'NONE',
      'skipped': false,
    });
  });

  test('rf04.3 la versión mínima se registra y un toque la quita', () async {
    final creada = await crear(
      const GoalDraft(text: 'Leer', minimalVersion: '1 página'),
    );
    final hoy = d('2026-12-25');
    await metas.recordMinimal(creada.id, hoy);
    var estados = (await metas.watchGoals().first).single.statuses;
    expect(estados[hoy], CheckInStatus.minimal);
    await metas.toggle(creada.id, hoy);
    estados = (await metas.watchGoals().first).single.statuses;
    expect(estados[hoy], CheckInStatus.none);
  });

  test('s02 sin versión mínima escrita no se registra', () async {
    final creada = await crear();
    await metas.recordMinimal(creada.id, d('2026-12-25'));
    expect((await metas.watchGoals().first).single.statuses, isEmpty);
    expect(await cola(), hasLength(1));
  });

  test('rf04.5 se corrigen 6 días atrás, nunca el futuro', () async {
    final creada = await crear();
    ahora = DateTime(2027, 1, 8, 9);
    Future<bool> marca(String fecha) async =>
        await metas.toggle(creada.id, d(fecha)) is Ok<void, GoalFailure>;

    expect(await marca('2027-01-08'), isTrue);
    expect(await marca('2027-01-02'), isTrue);
    expect(await marca('2027-01-01'), isFalse);
    expect(await marca('2027-01-09'), isFalse);
  });

  test('s04 no se marca un día anterior a la creación', () async {
    final creada = await crear();
    expect(
      await metas.toggle(creada.id, d('2026-12-24')),
      isA<Err<void, GoalFailure>>(),
    );
  });

  test('rf08.2 borrar la quita de Hoy y se puede recuperar', () async {
    final creada = await crear();
    await metas.delete(creada.id);
    expect(await metas.watchGoals().first, isEmpty);
    expect((await metas.watchDeleted().first).single.id, creada.id);

    await metas.restore(creada.id);
    expect((await metas.watchGoals().first).single.goal, creada);
    expect(await metas.watchDeleted().first, isEmpty);
    expect((await cola()).map((o) => o.type), [
      'createGoal',
      'deleteGoal',
      'restoreGoal',
    ]);
    expect(cuerpo((await cola()).last), {'id': creada.id});
  });

  test('rf05.6 recuperar días después deja la pausa', () async {
    final creada = await crear();
    ahora = DateTime(2026, 12, 28, 9);
    await metas.delete(creada.id);
    ahora = DateTime(2027, 1, 4, 9);
    await metas.restore(creada.id);
    final goal = (await metas.watchGoals().first).single.goal;
    expect(goal.schedules, [
      Schedule(d('2026-12-25'), const {1, 3, 5}),
      Schedule(d('2026-12-28'), const {}),
      Schedule(d('2027-01-04'), const {1, 3, 5}),
    ]);
  });

  test('rf08.2 a los 30 días ya no se puede recuperar', () async {
    final creada = await crear();
    await metas.delete(creada.id);
    ahora = ahora.add(const Duration(days: 30));
    expect(await metas.watchDeleted().first, isEmpty);
    expect(await metas.restore(creada.id), isA<Err<void, GoalFailure>>());
  });

  test('rf12.1 si la operación no se guarda, el cambio tampoco', () async {
    final creada = await crear();
    await db.customStatement('drop table pending_operations');
    expect(
      await metas.toggle(creada.id, d('2026-12-25')),
      isA<Err<void, GoalFailure>>(),
    );
    expect((await metas.watchGoals().first).single.statuses, isEmpty);
    expect(await metas.create(datos), isA<Err<Goal, GoalFailure>>());
    expect(await metas.watchGoals().first, hasLength(1));
  });

  test('rf12 cada operación tiene su propio id', () async {
    final creada = await crear();
    await metas.toggle(creada.id, d('2026-12-25'));
    final ids = (await cola()).map((o) => o.operationId).toSet();
    expect(ids, hasLength(2));
  });

  test('rf04 quien observa recibe cada cambio', () async {
    final creada = await crear();
    final vistos = <int>[];
    final escucha = metas.watchGoals().listen(
      (lista) => vistos.add(lista.single.statuses.length),
    );
    await pumpEventQueue();
    await metas.toggle(creada.id, d('2026-12-25'));
    await pumpEventQueue();
    await escucha.cancel();
    expect(vistos.first, 0);
    expect(vistos.last, 1);
  });

  test('p09 el orden es el de creación', () async {
    await crear(const GoalDraft(text: 'Primera'));
    await crear(const GoalDraft(text: 'Segunda'));
    final textos = (await metas.watchGoals().first).map(
      (g) => g.goal.details.text,
    );
    expect(textos, ['Primera', 'Segunda']);
  });
}

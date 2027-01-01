import 'dart:convert';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/core/database/app_database.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/data/goals_repository_impl.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/month/domain/month.dart';
import 'package:mismetas/features/today/domain/day_plan.dart';

import '../../support/goals.dart';

const hecho = CheckInStatus.done;

void main() {
  // El 25 de diciembre de 2026 es viernes.
  final hoy = d('2026-12-25');

  group('la pausa en una meta', () {
    final meta = goalOf(days: {1, 3, 5});

    test('rf26.1 con fecha final vuelve sola al día siguiente', () {
      final pausa = GoalPause(hoy, d('2027-01-03'));
      final enPausa = meta.paused(pausa);
      expect(enPausa.pauseAt(hoy), pausa);
      expect(enPausa.isScheduledOn(hoy), isFalse);
      expect(enPausa.isScheduledOn(d('2027-01-01')), isFalse);
      expect(enPausa.isScheduledOn(d('2027-01-04')), isTrue);
      expect(enPausa.pauseAt(d('2027-01-04')), isNull);
    });

    test('rf26.1 sin fecha final conserva los días, también el primero', () {
      final nueva = goalOf(days: {2}, createdOn: '$hoy');
      for (final m in [
        meta.reschedule(const Rhythm({2}), hoy, today: hoy),
        nueva,
      ]) {
        final enPausa = m.paused(GoalPause(hoy));
        expect(enPausa.pauseAt(hoy), GoalPause(hoy));
        expect(enPausa.rhythmOn(hoy).days, {2});
        expect(enPausa.resumed(hoy).daysOn(hoy), {2});
      }
    });

    test('rf26.1 se puede cambiar su fecha y reanudar antes', () {
      final larga = meta
          .paused(GoalPause(d('2026-12-20')))
          .paused(GoalPause(hoy, d('2026-12-31')));
      expect(larga.daysOn(d('2026-12-22')), isEmpty);
      expect(larga.daysOn(d('2027-01-01')), {1, 3, 5});
      final reanudada = larga.resumed(hoy);
      expect(reanudada.pauseAt(hoy), isNull);
      expect(reanudada.daysOn(hoy), {1, 3, 5});
      expect(reanudada.daysOn(d('2026-12-22')), isEmpty);
    });

    test('rf26.3 borrar y recuperar no la reanuda', () {
      final recuperada = meta
          .paused(GoalPause(d('2026-12-18')))
          .deleted(DateTime(2026, 12, 22))
          .restored(
            deletedOn: d('2026-12-22'),
            fulfilledThatDay: false,
            today: hoy,
          );
      expect(recuperada.pauseAt(hoy), isNotNull);
      expect(recuperada.rhythmOn(hoy).days, {1, 3, 5});
    });

    test('rf05.6 el tiempo en «Borradas» no se confunde con una pausa', () {
      final recuperada = meta
          .deleted(DateTime(2026, 12, 20))
          .restored(
            deletedOn: d('2026-12-20'),
            fulfilledThatDay: false,
            today: hoy,
          );
      expect(recuperada.pauseAt(hoy), isNull);
    });
  });

  group('lo que se calcula', () {
    final pausada = TrackedGoal(
      goalOf(createdOn: '2026-12-14')
          .paused(GoalPause(d('2026-12-17'), d('2026-12-23'))),
      {
        for (final dia in ['14', '15', '16', '24']) d('2026-12-$dia'): hecho,
      },
    );

    test('rf26.3 no rompe la racha ni la aumenta', () {
      expect(pausada.streak(d('2026-12-20')), 3);
      expect(pausada.streak(hoy), 4);
      expect(pausada.bestStreak(hoy), 4);
    });

    test('rf26.3 no pide rescate ni aparece en Hoy', () {
      final dia = d('2026-12-20');
      expect(pausada.needsRescue(d('2026-12-24')), isFalse);
      expect(DayPlan.of([pausada], dia, today: dia).total, 0);
      expect(DayPlan.of([pausada], dia, today: dia).off, isEmpty);
    });

    test('rf26.3 no cuenta en el porcentaje del mes', () {
      final mes = MonthSummary.of([pausada], Month.of(hoy), today: hoy);
      expect(mes.goals.single.total, 4);
      expect(mes.goals.single.done, 4);
    });
  });

  group('guardar', () {
    late AppDatabase db;
    late GoalUseCases metas;
    late DateTime ahora;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      ahora = DateTime(2026, 12, 25, 10);
      var siguiente = 0;
      String nuevoId() => 'id-${++siguiente}';
      metas = GoalUseCases(
        GoalsRepositoryImpl(db, nuevoId, () => ahora),
        nuevoId,
        () => ahora,
      );
    });
    tearDown(() => db.close());

    Future<String> crear([String texto = 'Leer']) async => (await metas.create(
      GoalDraft(text: texto, days: const {1, 5}),
    ) as Ok<Goal, GoalFailure>).value.id;

    Future<List<Map<String, dynamic>>> enviados() async => [
      for (final fila in await (db.select(
        db.pendingOperations,
      )..orderBy([(o) => OrderingTerm(expression: o.sequence)])).get())
        if (fila.type == 'updateGoal')
          jsonDecode(fila.payload) as Map<String, dynamic>,
    ];

    Future<TrackedGoal> leer(String id) async =>
        (await metas.watchGoals().first).singleWhere((g) => g.goal.id == id);

    test('rf26.1 pausar, cambiar la fecha y reanudar', () async {
      final id = await crear();
      await metas.pause(id, until: d('2026-12-31'));
      await metas.pause(id);
      await metas.resume(id);
      final base = {'id': id, 'baseRevision': 0};
      expect(await enviados(), [
        {
          ...base,
          'pause': {'from': '2026-12-25', 'until': '2026-12-31'},
        },
        {
          ...base,
          'pause': {'from': '2026-12-25', 'until': null},
        },
        {
          ...base,
          'days': ['MON', 'FRI'],
          'effectiveFrom': '2026-12-25',
        },
      ]);
      expect((await leer(id)).goal.pauseAt(hoy), isNull);
    });

    test('s123 si hoy ya se cumplió, empieza mañana', () async {
      final id = await crear();
      await metas.toggle(id, hoy);
      await metas.pause(id);
      final meta = await leer(id);
      expect(meta.goal.pauseAt(hoy), GoalPause(d('2026-12-26')));
      expect(meta.streak(hoy), 1);
      await metas.resume(id);
      expect((await leer(id)).goal.pauseAt(hoy), isNull);
    });

    test('rf26.1 la fecha final es posterior a hoy', () async {
      final id = await crear();
      expect(await metas.pause(id, until: hoy), isA<Err<void, GoalFailure>>());
      expect(await enviados(), isEmpty);
    });

    test('rf26.2 pausar todas respeta las que ya lo estaban', () async {
      final leer1 = await crear();
      final correr = await crear('Correr');
      await metas.pause(leer1, until: d('2026-12-28'));
      await metas.pauseAll(until: d('2027-01-10'));
      expect((await leer(leer1)).goal.pauseAt(hoy)!.until, d('2026-12-28'));
      expect((await leer(correr)).goal.pauseAt(hoy)!.until, d('2027-01-10'));
    });

    test('s119 editar el texto en pausa no la reanuda; los días, sí', () async {
      final id = await crear();
      await metas.pause(id);
      final borrador = GoalDraft.of((await leer(id)).goal);
      expect(borrador.days, {1, 5});
      await metas.edit(id, borrador.copyWith(text: 'Leer más'));
      expect((await leer(id)).goal.pauseAt(hoy), isNotNull);
      await metas.edit(id, borrador.copyWith(days: {2}));
      expect((await leer(id)).goal.pauseAt(hoy), isNull);
      expect((await leer(id)).goal.daysOn(hoy), {2});
    });
  });
}

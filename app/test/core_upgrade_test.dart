import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/core/database/app_database.dart';
import 'package:mismetas/core/ids.dart';
import 'package:mismetas/features/goals/data/goal_store.dart';
import 'package:mismetas/features/journal/data/journal_repository_impl.dart';
import 'package:mismetas/features/journal/domain/journal.dart';
import 'package:mismetas/features/planner/data/planner_repository_impl.dart';
import 'package:mismetas/features/planner/domain/planner.dart';
import 'package:mismetas/features/progress/data/progress_repository_impl.dart';

import 'support/goals.dart';

void main() {
  test('rnf09 actualizar desde la app 9 no pierde nada', () async {
    final base = AppDatabase(
      NativeDatabase.memory(
        setup: (sqlite) => sqlite.execute('''
          create table goals (id text not null primary key, "text" text not null,
            day_part text not null, cue text, why text, minimal_version text,
            photo_id text, created_on text not null, deleted_at integer,
            revision integer not null default 0);
          create table goal_schedules (
            goal_id text not null references goals (id) on delete cascade,
            effective_from text not null, days_mask integer not null,
            primary key (goal_id, effective_from));
          create table check_ins (id text not null primary key,
            goal_id text not null, local_date text not null,
            status text not null, revision integer not null default 0,
            unique (goal_id, local_date));
          create table pending_operations (
            sequence integer not null primary key autoincrement,
            operation_id text not null unique, type text not null,
            entity_id text not null, payload text not null,
            rejected integer not null default 0);
          create table app_state (key text not null primary key,
            value text not null);
          insert into goals (id, "text", day_part, created_on, revision)
            values ('m', 'Leer', 'ANYTIME', '2026-12-25', 4);
          insert into goal_schedules values ('m', '2026-12-25', 127);
          insert into check_ins values ('c', 'm', '2026-12-25', 'DONE', 5),
            ('c1', 'm', '2026-12-26', 'DONE', 6),
            ('c2', 'm', '2026-12-27', 'MINIMAL', 7),
            ('c3', 'm', '2026-12-28', 'DONE', 8),
            ('c4', 'm', '2026-12-29', 'DONE', 9),
            ('c5', 'm', '2026-12-30', 'DONE', 10),
            ('c6', 'm', '2026-12-31', 'DONE', 11),
            ('c7', 'n', '2026-12-25', 'DONE', 12),
            ('c8', 'n', '2026-12-26', 'NONE', 13);
          insert into pending_operations (operation_id, type, entity_id, payload)
            values ('o', 'recordCheckIn', 'c', '{"id":"c"}');
          insert into app_state values ('revision', '5'), ('owner', 'ana');
          pragma user_version = 4;
        '''),
      ),
    );
    addTearDown(base.close);
    final meta = (await GoalStore(base).find('m'))!.$1;
    expect(meta.goal.details.text, 'Leer');
    expect(meta.goal.restartedOn, isNull);
    expect(meta.isFulfilledOn(d('2026-12-25')), isTrue);
    expect(meta.skipped, isEmpty);
    expect(meta.amounts, isEmpty);
    expect(meta.goal.details.measure, isNull);
    expect(await base.select(base.chatMessages).get(), isEmpty);
    expect(meta.goal.details.important, isFalse);
    expect(meta.restDays, isEmpty);
    expect(meta.hours, isEmpty);
    expect(meta.reasons, isEmpty);
    expect(
      await JournalRepositoryImpl(base, newUuidV7).watch().first,
      const Journal(),
    );
    expect(await base.select(base.pendingOperations).get(), hasLength(1));
    // S-64: los logros que ya tenía no se celebran, y se cuentan una sola vez.
    final progreso = ProgressRepositoryImpl(base, newUuidV7);
    final antes = await progreso.watch().first;
    expect(antes.celebrated, {(goalId: 'm', milestone: 7)});
    expect(antes.toCelebrate, isEmpty);
    expect(antes.previousAchievements, isTrue);
    await progreso.forgetPreviousAchievements();
    expect((await progreso.watch().first).previousAchievements, isFalse);
    // Vuelve a descargarlo todo, sin cambiar de cuenta.
    expect(await base.readState(StateKey.revision), isNull);
    expect(await base.readState(StateKey.owner), 'ana');
  });

  test('rnf13 actualizar desde la app 17 conserva las notas y agrega las '
      'tablas de la parte 3.4', () async {
    final base = AppDatabase(
      NativeDatabase.memory(
        setup: (sqlite) => sqlite.execute('''
          create table day_notes (local_date text not null primary key,
            "text" text not null, mood text,
            revision integer not null default 0);
          create table note_conflicts (local_date text not null primary key,
            "text" text not null, mood text);
          create table month_reviews (month text not null primary key,
            helped text not null, change text not null,
            revision integer not null default 0);
          create table app_state (key text not null primary key,
            value text not null);
          insert into day_notes values ('2026-12-31', 'Un buen día', 'HAPPY', 7);
          insert into app_state values ('revision', '7'),
            ('reviewOffered', '2026-12-01');
          pragma user_version = 12;
        '''),
      ),
    );
    addTearDown(base.close);
    final diario = await JournalRepositoryImpl(base, newUuidV7).watch().first;
    expect(diario.noteOn(d('2026-12-31')).text, 'Un buen día');
    expect(diario.offeredMonth, d('2026-12-01'));
    expect(diario.offeredYear, isNull);
    expect(diario.letters, isEmpty);
    expect(diario.wins, isEmpty);
    expect(await base.readState(StateKey.revision), isNull);
  });

  test(
    'rnf13 actualizar desde la app 13 conserva lo que falta enviar',
    () async {
      final base = AppDatabase(
        NativeDatabase.memory(
          setup: (sqlite) => sqlite.execute('''
          create table goals (id text not null primary key, "text" text not null,
            day_part text not null, cue text, why text, minimal_version text,
            photo_id text, created_on text not null, deleted_at integer,
            restarted_on text, target integer, unit text,
            duration_minutes integer, important integer not null default 0,
            revision integer not null default 0);
          create table goal_schedules (
            goal_id text not null references goals (id) on delete cascade,
            effective_from text not null, days_mask integer not null,
            primary key (goal_id, effective_from));
          create table check_ins (id text not null primary key,
            goal_id text not null, local_date text not null,
            status text not null, skipped integer not null default 0,
            amount integer not null default 0, target integer,
            revision integer not null default 0, unique (goal_id, local_date));
          create table rest_days (local_date text not null primary key,
            resting integer not null, revision integer not null default 0);
          create table pending_operations (
            sequence integer not null primary key autoincrement,
            operation_id text not null unique, type text not null,
            entity_id text not null, payload text not null,
            rejected integer not null default 0);
          create table app_state (key text not null primary key,
            value text not null);
          insert into goals (id, "text", day_part, created_on, target, revision)
            values ('m', 'Leer', 'ANYTIME', '2026-12-25', 8, 4);
          insert into goal_schedules values ('m', '2026-12-25', 127);
          insert into check_ins (id, goal_id, local_date, status, amount)
            values ('c', 'm', '2026-12-25', 'NONE', 3);
          insert into rest_days values ('2026-12-26', 1, 5);
          insert into pending_operations (operation_id, type, entity_id, payload)
            values ('o', 'addAmount', 'c', '{"id":"c","goalId":"m"}');
          insert into app_state values ('revision', '5'), ('owner', 'ana');
          pragma user_version = 8;
        '''),
        ),
      );
      addTearDown(base.close);
      final meta = (await GoalStore(base).find('m'))!.$1;
      expect(meta.goal.details.text, 'Leer');
      expect(meta.goal.details.areaId, isNull);
      expect(meta.goal.details.quitting, isFalse);
      expect(meta.goal.details.ramp, isNull);
      expect(meta.goal.schedules.single.weeklyTimes, isNull);
      expect(meta.amounts[d('2026-12-25')]!.amount, 3);
      expect(meta.restDays, {d('2026-12-26')});
      expect(meta.hours, isEmpty);
      expect(meta.reasons, isEmpty);
      expect(await base.select(base.areas).get(), isEmpty);
      expect(
        await JournalRepositoryImpl(base, newUuidV7).watch().first,
        const Journal(),
      );
      expect(
        await PlannerRepositoryImpl(base, newUuidV7).watch().first,
        Planner.of(const []),
      );
      final pendiente = await base.select(base.pendingOperations).getSingle();
      expect(pendiente.operationId, 'o');
      expect(pendiente.payload, '{"id":"c","goalId":"m"}');
      expect(await base.readState(StateKey.revision), isNull);
      expect(await base.readState(StateKey.owner), 'ana');
    },
  );
}

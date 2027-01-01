import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/core/database/app_database.dart';

void main() {
  test('rf12 actualizar la app conserva lo que ya estaba guardado', () async {
    final base = AppDatabase(
      NativeDatabase.memory(
        // Las tablas de la versión 1 que cambian en la 2.
        setup: (sqlite) => sqlite.execute('''
          create table goals (id text not null primary key, "text" text not null,
            day_part text not null, cue text, why text, minimal_version text,
            created_on text not null, deleted_at integer,
            revision integer not null default 0);
          create table goal_schedules (
            goal_id text not null references goals (id) on delete cascade,
            effective_from text not null, days_mask integer not null,
            primary key (goal_id, effective_from));
          create table check_ins (id text not null primary key,
            goal_id text not null references goals (id) on delete cascade,
            local_date text not null, status text not null,
            revision integer not null default 0, unique (goal_id, local_date));
          create table pending_operations (
            sequence integer not null primary key autoincrement,
            operation_id text not null unique, type text not null,
            entity_id text not null, payload text not null);
          create table app_state (key text not null primary key,
            value text not null);
          insert into goals (id, "text", day_part, created_on)
            values ('m', 'Leer', 'ANYTIME', '2026-12-25');
          insert into check_ins (id, goal_id, local_date, status)
            values ('c', 'm', '2026-12-25', 'DONE');
          insert into pending_operations (operation_id, type, entity_id, payload)
            values ('o', 'deleteGoal', 'm', '{"id":"m"}');
          pragma user_version = 1;
        '''),
      ),
    );
    addTearDown(base.close);
    expect((await base.select(base.checkIns).getSingle()).status, 'DONE');
    expect(
      (await base.select(base.pendingOperations).getSingle()).rejected,
      isFalse,
    );
    expect((await base.select(base.goals).getSingle()).photoId, isNull);
    expect(await base.select(base.pendingPhotos).get(), isEmpty);
    // Un registro puede llegar antes que su meta.
    await base
        .into(base.checkIns)
        .insert(
          CheckInsCompanion.insert(
            id: 'c2',
            goalId: 'otra',
            localDate: '2026-12-25',
            status: 'DONE',
          ),
        );
  });
}

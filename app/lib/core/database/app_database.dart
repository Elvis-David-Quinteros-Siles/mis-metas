import 'package:drift/drift.dart';

part 'app_database.g.dart';

@DataClassName('GoalRow')
class Goals extends Table {
  TextColumn get id => text()();
  TextColumn get content => text().named('text')();
  TextColumn get dayPart => text()();
  TextColumn get cue => text().nullable()();
  TextColumn get why => text().nullable()();
  TextColumn get minimalVersion => text().nullable()();

  /// Id del servidor, o el de este teléfono mientras falta subirla.
  TextColumn get photoId => text().nullable()();
  TextColumn get createdOn => text()();

  /// Milisegundos desde 1970.
  IntColumn get deletedAt => integer().nullable()();

  /// «Empezar de nuevo».
  TextColumn get restartedOn => text().nullable()();

  /// Cantidad o duración, nunca las dos (S-67).
  IntColumn get target => integer().nullable()();
  TextColumn get unit => text().nullable()();
  IntColumn get durationMinutes => integer().nullable()();
  BoolColumn get important => boolean().withDefault(const Constant(false))();

  /// Puede ser un área de la app, o una que ya se quitó.
  TextColumn get areaId => text().nullable()();

  /// Hábito para dejar (RF-28).
  BoolColumn get quitting => boolean().withDefault(const Constant(false))();

  /// Subir poco a poco (RF-29). Los tres van juntos o son nulos.
  IntColumn get rampTo => integer().nullable()();
  IntColumn get rampBy => integer().nullable()();
  TextColumn get rampSince => text().nullable()();
  IntColumn get revision => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('ScheduleRow')
class GoalSchedules extends Table {
  TextColumn get goalId =>
      text().references(Goals, #id, onDelete: KeyAction.cascade)();
  TextColumn get effectiveFrom => text()();
  IntColumn get daysMask => integer()();

  /// Veces por semana; nulo con días fijos.
  IntColumn get weeklyTimes => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {goalId, effectiveFrom};
}

@DataClassName('CheckInRow')
class CheckIns extends Table {
  TextColumn get id => text()();

  /// Sin referencia: un registro puede llegar del servidor antes que su meta.
  TextColumn get goalId => text()();
  TextColumn get localDate => text()();
  TextColumn get status => text()();

  /// «Hoy no puedo». Solo con el estado `NONE`.
  BoolColumn get skipped => boolean().withDefault(const Constant(false))();
  IntColumn get amount => integer().withDefault(const Constant(0))();

  /// La cantidad que tenía la meta ese día (RF-20.6).
  IntColumn get target => integer().nullable()();

  /// Por qué no se pudo. Solo con `skipped` (RF-32.4).
  TextColumn get reason => text().nullable()();
  TextColumn get reasonText => text().nullable()();

  /// Hora local, sin minutos, en que se cumplió (RF-33.2).
  IntColumn get doneHour => integer().nullable()();
  IntColumn get revision => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {goalId, localDate},
  ];
}

/// Fechas de descanso. Quitar uno guarda `resting` falso.
@DataClassName('RestDayRow')
class RestDays extends Table {
  TextColumn get localDate => text()();
  BoolColumn get resting => boolean()();
  IntColumn get revision => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {localDate};
}

/// Las de la app solo tienen fila si la persona las cambió o las quitó. Quitar
/// una borra su nombre y guarda `removed`.
@DataClassName('AreaRow')
class Areas extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  IntColumn get style => integer()();
  BoolColumn get removed => boolean().withDefault(const Constant(false))();
  IntColumn get revision => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Sin referencia a la meta, como los registros. Nulos mientras está activo:
/// `endedOn` y `ending`.
@DataClassName('ChallengeRow')
class Challenges extends Table {
  TextColumn get id => text()();
  TextColumn get goalId => text()();
  IntColumn get days => integer()();
  TextColumn get startedOn => text()();
  TextColumn get endedOn => text().nullable()();
  TextColumn get ending => text().nullable()();
  IntColumn get revision => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Quitar un premio borra su texto y guarda `removed`.
@DataClassName('RewardRow')
class Rewards extends Table {
  TextColumn get id => text()();
  TextColumn get goalId => text()();
  IntColumn get milestone => integer().nullable()();
  TextColumn get challengeId => text().nullable()();
  TextColumn get content => text().named('text')();
  TextColumn get enjoyedOn => text().nullable()();
  BoolColumn get removed => boolean().withDefault(const Constant(false))();
  IntColumn get revision => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Logros que este teléfono ya celebró. No se sincroniza (S-63).
@DataClassName('CelebrationRow')
class Celebrations extends Table {
  TextColumn get goalId => text()();
  IntColumn get milestone => integer()();

  @override
  Set<Column<Object>> get primaryKey => {goalId, milestone};
}

/// Metas grandes. Quitar una borra sus textos y guarda `removed`; lo mismo en
/// los pasos, las tareas y las fechas especiales.
@DataClassName('ProjectRow')
class Projects extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get why => text().nullable()();
  TextColumn get areaId => text().nullable()();
  TextColumn get dueOn => text().nullable()();

  /// Nulo mientras está en marcha.
  TextColumn get finishedOn => text().nullable()();
  BoolColumn get removed => boolean().withDefault(const Constant(false))();
  IntColumn get revision => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Sin referencia: un paso puede llegar antes que su meta grande.
@DataClassName('ProjectStepRow')
class ProjectSteps extends Table {
  TextColumn get id => text()();
  TextColumn get projectId => text()();
  TextColumn get content => text().named('text')();
  IntColumn get position => integer()();
  TextColumn get plannedOn => text().nullable()();
  TextColumn get doneOn => text().nullable()();
  BoolColumn get removed => boolean().withDefault(const Constant(false))();
  IntColumn get revision => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('TaskRow')
class Tasks extends Table {
  TextColumn get id => text()();
  TextColumn get content => text().named('text')();

  /// Nulo: «Algún día».
  TextColumn get plannedOn => text().nullable()();
  TextColumn get doneOn => text().nullable()();
  BoolColumn get removed => boolean().withDefault(const Constant(false))();
  IntColumn get revision => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('SpecialDateRow')
class SpecialDates extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get onDate => text()();
  BoolColumn get yearly => boolean()();

  /// 0, 1 o 7 días antes. Nulo: sin recuerdo.
  IntColumn get remindBefore => integer().nullable()();
  BoolColumn get removed => boolean().withDefault(const Constant(false))();
  IntColumn get revision => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Lo que va primero en una fecha.
@DataClassName('DayFocusRow')
class DayFocusRows extends Table {
  TextColumn get localDate => text()();

  /// Los ids, en orden y en JSON.
  TextColumn get itemIds => text()();
  IntColumn get revision => integer().withDefault(const Constant(0))();

  @override
  String get tableName => 'day_focus';

  @override
  Set<Column<Object>> get primaryKey => {localDate};
}

/// La nota y el ánimo de una fecha. Borrada, queda con el texto vacío.
@DataClassName('DayNoteRow')
class DayNotes extends Table {
  TextColumn get localDate => text()();
  TextColumn get content => text().named('text')();
  TextColumn get mood => text().nullable()();

  /// La última que se recibió del servidor: de ahí parte el próximo cambio.
  IntColumn get revision => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {localDate};
}

/// Lo escrito aquí cuando otro teléfono ya había cambiado esa nota. Queda en
/// este teléfono hasta que la persona elija (S-110).
@DataClassName('NoteConflictRow')
class NoteConflicts extends Table {
  TextColumn get localDate => text()();
  TextColumn get content => text().named('text')();
  TextColumn get mood => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {localDate};
}

/// Las respuestas de la revisión de un mes.
@DataClassName('MonthReviewRow')
class MonthReviews extends Table {
  /// Su primer día.
  TextColumn get month => text()();
  TextColumn get helped => text()();
  TextColumn get change => text()();
  IntColumn get revision => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {month};
}

/// Las cartas al yo del futuro. Quitada, queda con el texto vacío.
@DataClassName('LetterRow')
class Letters extends Table {
  TextColumn get id => text()();
  TextColumn get content => text().named('text')();
  TextColumn get writtenOn => text()();
  TextColumn get openOn => text()();

  /// Nulo mientras sigue cerrada.
  TextColumn get openedOn => text().nullable()();
  BoolColumn get removed => boolean().withDefault(const Constant(false))();
  IntColumn get revision => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Lo agregado a mano a «Lo logré».
@DataClassName('WinRow')
class Wins extends Table {
  TextColumn get id => text()();
  TextColumn get content => text().named('text')();
  TextColumn get onDate => text()();
  BoolColumn get removed => boolean().withDefault(const Constant(false))();
  IntColumn get revision => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Cambios que todavía no recibió el servidor, en orden.
@DataClassName('PendingOperationRow')
class PendingOperations extends Table {
  IntColumn get sequence => integer().autoIncrement()();
  TextColumn get operationId => text().unique()();
  TextColumn get type => text()();

  /// En un descanso, una nota o lo elegido para un día, su fecha; en una
  /// revisión, su mes. Al terminar un reto, el id de la meta.
  TextColumn get entityId => text()();

  /// Datos de la operación, con los nombres del esquema GraphQL.
  TextColumn get payload => text()();

  /// El servidor no la aceptó. Ella y las siguientes de su meta esperan a que
  /// la persona decida.
  BoolColumn get rejected => boolean().withDefault(const Constant(false))();
}

/// Fotos que faltan subir. Cada meta tiene una como máximo.
@DataClassName('PendingPhotoRow')
class PendingPhotos extends Table {
  TextColumn get goalId => text()();

  /// Nombre del archivo en este teléfono.
  TextColumn get photoId => text()();

  /// El servidor no la aceptó.
  BoolColumn get rejected => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {goalId};
}

/// Horarios de los avisos: una sola fila, o ninguna si son los de siempre.
@DataClassName('ReminderRow')
class ReminderRows extends Table {
  IntColumn get id => integer().withDefault(const Constant(0))();

  /// Formato `07:40`.
  TextColumn get morningTime => text()();
  BoolColumn get morningEnabled => boolean()();
  TextColumn get eveningTime => text()();
  BoolColumn get eveningEnabled => boolean()();

  @override
  String get tableName => 'reminder_settings';

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// La conversación con la IA. Vive solo en este teléfono (P-24).
@DataClassName('ChatMessageRow')
class ChatMessages extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get author => text()();
  TextColumn get content => text().named('text')();

  /// Las propuestas del mensaje y qué se decidió con cada una, en JSON.
  TextColumn get proposals => text().withDefault(const Constant('[]'))();
}

@DataClassName('AppStateRow')
class AppStates extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  String get tableName => 'app_state';

  @override
  Set<Column<Object>> get primaryKey => {key};
}

/// Lo que se guarda en `app_state`.
enum StateKey {
  owner,
  theme,
  lastOpening,
  guideShown,

  /// Hasta dónde se recibieron los cambios del servidor.
  revision,

  /// La última zona horaria que recibió el servidor.
  timeZone,
  reminderGoals,
  reminderExact,
  reminderOffered,

  /// Días cumplidos de metas ya eliminadas (S-65).
  purgedDays,

  /// Falta contar que ya había logros al actualizar la app (S-64).
  previousAchievements,

  /// `false` si la persona apagó la frase del día.
  dailyPhrase,

  /// El temporizador en marcha o en pausa (RF-21.8).
  timer,

  /// Ya se explicó que el aviso final puede llegar tarde (S-80).
  timerExplained,

  /// El sonido de fondo elegido.
  timerSound,

  /// La persona aceptó qué datos se envían a la IA (RF-23.1).
  coachAccepted,

  /// El orden aceptado para una fecha (RF-23.6).
  dayPlan,

  /// Desde cuántas metas al día se sugiere empezar con menos (RF-26.6).
  goalLimit,

  /// El último mes cuya revisión se ofreció en Hoy (RF-33.6).
  reviewOffered,

  /// El último año cuyo resumen se ofreció en Hoy (RF-34.6).
  yearOffered,
}

/// Fuente de verdad de la interfaz. Aquí no se guardan tokens.
@DriftDatabase(
  tables: [
    Goals,
    GoalSchedules,
    CheckIns,
    RestDays,
    Areas,
    Projects,
    ProjectSteps,
    Tasks,
    SpecialDates,
    DayFocusRows,
    DayNotes,
    NoteConflicts,
    MonthReviews,
    Letters,
    Wins,
    Challenges,
    Rewards,
    Celebrations,
    PendingOperations,
    PendingPhotos,
    ReminderRows,
    ChatMessages,
    AppStates,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 13;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (migrator, from, to) async {
      if (from < 2) {
        await migrator.addColumn(pendingOperations, pendingOperations.rejected);
        await migrator.alterTable(
          TableMigration(
            checkIns,
            newColumns: [
              checkIns.skipped,
              checkIns.amount,
              checkIns.target,
              checkIns.reason,
              checkIns.reasonText,
              checkIns.doneHour,
            ],
          ),
        );
      }
      if (from < 3) await migrator.createTable(reminderRows);
      if (from < 4) {
        await migrator.addColumn(goals, goals.photoId);
        await migrator.createTable(pendingPhotos);
      }
      if (from < 5) {
        await migrator.addColumn(goals, goals.restartedOn);
        if (from >= 2) await migrator.addColumn(checkIns, checkIns.skipped);
        await migrator.createTable(restDays);
      }
      if (from < 6) {
        await migrator.createTable(challenges);
        await migrator.createTable(rewards);
        await migrator.createTable(celebrations);
        if (await markReachedCelebrated() > 0) {
          await writeState(StateKey.previousAchievements, 'true');
        }
      }
      if (from < 7) {
        await migrator.addColumn(goals, goals.target);
        await migrator.addColumn(goals, goals.unit);
        await migrator.addColumn(goals, goals.durationMinutes);
        await migrator.addColumn(goals, goals.important);
        if (from >= 2) {
          await migrator.addColumn(checkIns, checkIns.amount);
          await migrator.addColumn(checkIns, checkIns.target);
        }
      }
      if (from < 8) await migrator.createTable(chatMessages);
      if (from < 9) {
        await migrator.addColumn(goals, goals.areaId);
        await migrator.createTable(areas);
      }
      if (from < 10) {
        await migrator.addColumn(goalSchedules, goalSchedules.weeklyTimes);
        await migrator.addColumn(goals, goals.quitting);
        await migrator.addColumn(goals, goals.rampTo);
        await migrator.addColumn(goals, goals.rampBy);
        await migrator.addColumn(goals, goals.rampSince);
      }
      if (from < 11) {
        await migrator.createTable(projects);
        await migrator.createTable(projectSteps);
        await migrator.createTable(tasks);
        await migrator.createTable(specialDates);
        await migrator.createTable(dayFocusRows);
      }
      if (from < 12) {
        if (from >= 2) {
          await migrator.addColumn(checkIns, checkIns.reason);
          await migrator.addColumn(checkIns, checkIns.reasonText);
          await migrator.addColumn(checkIns, checkIns.doneHour);
        }
        await migrator.createTable(dayNotes);
        await migrator.createTable(noteConflicts);
        await migrator.createTable(monthReviews);
      }
      if (from < 13) {
        await migrator.createTable(letters);
        await migrator.createTable(wins);
      }
      // La versión anterior descartó lo que no conocía: se recibe de nuevo.
      await forgetRevision();
    },
    beforeOpen: (_) => customStatement('pragma foreign_keys = on'),
  );

  /// Avisa al empezar y cada vez que cambia alguna de [tables].
  ///
  /// Drift comparte las consultas con el mismo texto y solo observa las tablas
  /// de la primera: por eso el texto lleva sus nombres.
  Stream<void> watchTables(
    Set<ResultSetImplementation<dynamic, dynamic>> tables,
  ) {
    final names = [for (final table in tables) table.entityName]..sort();
    return customSelect(
      "select '${names.join(' ')}'",
      readsFrom: tables,
    ).watch();
  }

  /// Hace que la próxima vez se reciba todo de nuevo.
  Future<void> forgetRevision() => (delete(
    appStates,
  )..where((s) => s.key.equals(StateKey.revision.name))).go();

  /// Da por celebrados los logros ya alcanzados: los que había al actualizar y
  /// los que llegan de otro teléfono. Devuelve cuántos anotó.
  Future<int> markReachedCelebrated() => customUpdate(
    'insert or ignore into celebrations (goal_id, milestone) '
    'select goal_id, milestone from '
    '(select goal_id, count(*) as days from check_ins '
    "where status in ('DONE', 'MINIMAL') group by goal_id) "
    'join (select 7 as milestone union select 30 union select 100) '
    'on days >= milestone',
    updates: {celebrations},
  );

  Future<void> markCelebrated(Iterable<(String, int)> achievements) => batch(
    (batch) => batch.insertAll(celebrations, [
      for (final (goalId, milestone) in achievements)
        CelebrationsCompanion.insert(goalId: goalId, milestone: milestone),
    ], mode: InsertMode.insertOrIgnore),
  );

  /// El premio de ese logro o reto, aunque se haya quitado.
  Future<RewardRow?> sameReward(
    String goalId,
    int? milestone,
    String? challengeId,
  ) async =>
      (await (select(rewards)
                ..where((r) => isSameReward(r, goalId, milestone, challengeId)))
              .get())
          .firstOrNull;

  Expression<bool> isSameReward(
    $RewardsTable r,
    String goalId,
    int? milestone,
    String? challengeId,
  ) => challengeId == null
      ? r.goalId.equals(goalId) & r.milestone.equals(milestone!)
      : r.challengeId.equals(challengeId);

  SingleOrNullSelectable<String> _state(StateKey key) => (select(
    appStates,
  )..where((row) => row.key.equals(key.name))).map((r) => r.value);

  Future<String?> readState(StateKey key) => _state(key).getSingleOrNull();

  Stream<String?> watchState(StateKey key) => _state(key).watchSingleOrNull();

  Future<void> deleteState(StateKey key) =>
      (delete(appStates)..where((row) => row.key.equals(key.name))).go();

  Future<void> writeState(StateKey key, String value) => into(appStates)
      .insertOnConflictUpdate(
        AppStatesCompanion.insert(key: key.name, value: value),
      );
}

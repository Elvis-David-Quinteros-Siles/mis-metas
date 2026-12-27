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

/// Cambios que todavía no recibió el servidor, en orden.
@DataClassName('PendingOperationRow')
class PendingOperations extends Table {
  IntColumn get sequence => integer().autoIncrement()();
  TextColumn get operationId => text().unique()();
  TextColumn get type => text()();

  /// En un descanso, su fecha.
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
}

/// Fuente de verdad de la interfaz. Aquí no se guardan tokens.
@DriftDatabase(
  tables: [
    Goals,
    GoalSchedules,
    CheckIns,
    RestDays,
    PendingOperations,
    PendingPhotos,
    ReminderRows,
    AppStates,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (migrator, from, to) async {
      if (from < 2) {
        await migrator.addColumn(pendingOperations, pendingOperations.rejected);
        await migrator.alterTable(
          TableMigration(checkIns, newColumns: [checkIns.skipped]),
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
        // La versión anterior descartó lo que no conocía: se recibe de nuevo.
        await forgetRevision();
      }
    },
    beforeOpen: (_) => customStatement('pragma foreign_keys = on'),
  );

  /// Hace que la próxima vez se reciba todo de nuevo.
  Future<void> forgetRevision() => (delete(
    appStates,
  )..where((s) => s.key.equals(StateKey.revision.name))).go();

  SingleOrNullSelectable<String> _state(StateKey key) => (select(
    appStates,
  )..where((row) => row.key.equals(key.name))).map((r) => r.value);

  Future<String?> readState(StateKey key) => _state(key).getSingleOrNull();

  Stream<String?> watchState(StateKey key) => _state(key).watchSingleOrNull();

  Future<void> writeState(StateKey key, String value) => into(appStates)
      .insertOnConflictUpdate(
        AppStatesCompanion.insert(key: key.name, value: value),
      );
}

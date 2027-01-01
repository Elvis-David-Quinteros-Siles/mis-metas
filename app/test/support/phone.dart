import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:mismetas/core/database/app_database.dart';
import 'package:mismetas/core/ids.dart';
import 'package:mismetas/core/photo_files.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/auth/data/local_data_impl.dart';
import 'package:mismetas/features/goals/data/areas_repository_impl.dart';
import 'package:mismetas/features/goals/data/goals_repository_impl.dart';
import 'package:mismetas/features/goals/data/photos_repository_impl.dart';
import 'package:mismetas/features/goals/domain/area_use_cases.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/journal/data/journal_repository_impl.dart';
import 'package:mismetas/features/journal/domain/journal_use_cases.dart';
import 'package:mismetas/features/planner/data/planner_repository_impl.dart';
import 'package:mismetas/features/planner/domain/planner_use_cases.dart';
import 'package:mismetas/features/progress/data/progress_repository_impl.dart';
import 'package:mismetas/features/progress/domain/progress_use_cases.dart';
import 'package:mismetas/features/sync/data/sync_api.dart';
import 'package:mismetas/features/sync/data/sync_repository_impl.dart';
import 'package:mismetas/features/sync/domain/sync_use_cases.dart';

import 'fake_http.dart';
import 'fake_server.dart';

/// Un teléfono con su base en memoria y su propia conexión.
class Phone {
  Phone(Dio dio, this.now) {
    goalsRepository = GoalsRepositoryImpl(db, newUuidV7, now);
    goals = GoalUseCases(goalsRepository, newUuidV7, now);
    areas = AreaUseCases(AreasRepositoryImpl(db, newUuidV7), newUuidV7);
    planner = PlannerUseCases(
      PlannerRepositoryImpl(db, newUuidV7),
      newUuidV7,
      now,
    );
    journal = JournalUseCases(
      JournalRepositoryImpl(db, newUuidV7),
      newUuidV7,
      now,
    );
    progress = ProgressUseCases(
      ProgressRepositoryImpl(db, newUuidV7),
      newUuidV7,
      now,
    );
    photos = PhotosRepositoryImpl(
      db,
      files,
      dio,
      pick: (_) async => camera,
      newId: newUuidV7,
    );
    repository = SyncRepositoryImpl(
      db,
      SyncApi(dio),
      files,
      online: online.stream,
      timeZone: () async => timeZone,
      newId: newUuidV7,
      now: now,
    );
    sync = SyncUseCases(repository);
  }

  factory Phone.of(FakeServer server, DateTime Function() now) {
    final http = FakeHttp();
    server.connect(http);
    final dio = Dio(BaseOptions(baseUrl: 'http://servidor'))
      ..httpClientAdapter = http;
    return Phone(dio, now)..http = http;
  }

  final DateTime Function() now;
  final db = AppDatabase(NativeDatabase.memory());
  final online = StreamController<bool>.broadcast();
  late final FakeHttp http;
  final _folder = Directory.systemTemp.createTempSync('mismetas');
  late final files = PhotoFiles(() async => _folder);
  late final GoalsRepositoryImpl goalsRepository;
  late final GoalUseCases goals;
  late final AreaUseCases areas;
  late final PlannerUseCases planner;
  late final JournalUseCases journal;
  late final ProgressUseCases progress;
  late final PhotosRepositoryImpl photos;

  /// Lo que devuelve la cámara.
  Uint8List? camera;
  late final SyncRepositoryImpl repository;
  late final SyncUseCases sync;
  late final local = LocalDataImpl(db, files);
  String timeZone = 'America/La_Paz';

  Future<List<TrackedGoal>> get active => goals.watchGoals().first;
  Future<TrackedGoal> get only async => (await active).single;
  Future<List<Goal>> get deleted => goals.watchDeleted().first;

  Future<Goal> create(GoalDraft draft) async =>
      (await goals.create(draft) as Ok<Goal, GoalFailure>).value;

  /// Cambia solo lo indicado, como hace el formulario.
  Future<void> edit(String id, GoalDraft Function(GoalDraft) change) async {
    final goal = (await active).firstWhere((g) => g.goal.id == id).goal;
    await goals.edit(id, change(GoalDraft.of(goal)));
  }

  Future<List<PendingOperationRow>> get queue => (db.select(
    db.pendingOperations,
  )..orderBy([(o) => OrderingTerm(expression: o.sequence)])).get();

  Future<void> close() async {
    await online.close();
    await db.close();
    await _folder.delete(recursive: true);
  }
}

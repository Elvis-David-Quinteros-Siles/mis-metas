import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show LazyDatabase;
import 'package:drift/native.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:injectable/injectable.dart';
import 'package:mismetas/core/database/app_database.dart';
import 'package:mismetas/core/ids.dart';
import 'package:mismetas/core/key_value_store.dart';
import 'package:mismetas/core/phone_notifications.dart';
import 'package:mismetas/core/photo_files.dart';
import 'package:mismetas/features/auth/data/auth_api.dart';
import 'package:mismetas/features/auth/data/auth_interceptor.dart';
import 'package:mismetas/features/auth/data/auth_repository_impl.dart';
import 'package:mismetas/features/auth/data/google_tokens.dart';
import 'package:mismetas/features/auth/data/local_data_impl.dart';
import 'package:mismetas/features/auth/data/session_manager.dart';
import 'package:mismetas/features/auth/data/token_store.dart';
import 'package:mismetas/features/auth/domain/auth_repository.dart';
import 'package:mismetas/features/auth/domain/auth_use_cases.dart';
import 'package:mismetas/features/auth/domain/local_data.dart';
import 'package:mismetas/features/auth/presentation/auth_bloc.dart';
import 'package:mismetas/features/coach/data/coach_repository_impl.dart';
import 'package:mismetas/features/coach/domain/coach.dart';
import 'package:mismetas/features/coach/presentation/coach_bloc.dart';
import 'package:mismetas/features/companion/data/companion_repository_impl.dart';
import 'package:mismetas/features/companion/data/companion_store_impl.dart';
import 'package:mismetas/features/companion/domain/companion.dart';
import 'package:mismetas/features/companion/domain/companion_use_cases.dart';
import 'package:mismetas/features/goals/data/areas_repository_impl.dart';
import 'package:mismetas/features/goals/data/goals_repository_impl.dart';
import 'package:mismetas/features/goals/data/phone_photo_picker.dart';
import 'package:mismetas/features/goals/data/photos_repository_impl.dart';
import 'package:mismetas/features/goals/domain/area_use_cases.dart';
import 'package:mismetas/features/goals/domain/areas_repository.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/goals/domain/goals_repository.dart';
import 'package:mismetas/features/goals/domain/photos.dart';
import 'package:mismetas/features/onboarding/domain/guide.dart';
import 'package:mismetas/features/onboarding/presentation/guide_cubit.dart';
import 'package:mismetas/features/journal/data/journal_repository_impl.dart';
import 'package:mismetas/features/journal/domain/journal_repository.dart';
import 'package:mismetas/features/journal/domain/journal_use_cases.dart';
import 'package:mismetas/features/planner/data/planner_repository_impl.dart';
import 'package:mismetas/features/planner/domain/planner_repository.dart';
import 'package:mismetas/features/planner/domain/planner_use_cases.dart';
import 'package:mismetas/features/progress/data/progress_repository_impl.dart';
import 'package:mismetas/features/progress/domain/progress_repository.dart';
import 'package:mismetas/features/progress/domain/progress_use_cases.dart';
import 'package:mismetas/features/progress/presentation/progress_cubit.dart';
import 'package:mismetas/features/reminders/data/android_reminders.dart';
import 'package:mismetas/features/reminders/data/reminders_repository_impl.dart';
import 'package:mismetas/features/reminders/domain/phone_reminders.dart';
import 'package:mismetas/features/reminders/domain/reminder_use_cases.dart';
import 'package:mismetas/features/reminders/domain/reminders_repository.dart';
import 'package:mismetas/features/reminders/presentation/reminders_cubit.dart';
import 'package:mismetas/features/settings/data/preferences_repository_impl.dart';
import 'package:mismetas/features/settings/domain/goal_limit.dart';
import 'package:mismetas/features/settings/domain/phrase_use_cases.dart';
import 'package:mismetas/features/settings/domain/preferences_repository.dart';
import 'package:mismetas/features/settings/domain/theme_use_cases.dart';
import 'package:mismetas/features/settings/presentation/phrase_cubit.dart';
import 'package:mismetas/features/settings/presentation/theme_cubit.dart';
import 'package:mismetas/features/sync/data/sync_api.dart';
import 'package:mismetas/features/sync/data/sync_repository_impl.dart';
import 'package:mismetas/features/sync/domain/sync_repository.dart';
import 'package:mismetas/features/sync/domain/sync_use_cases.dart';
import 'package:mismetas/features/sync/presentation/sync_cubit.dart';
import 'package:mismetas/features/timer/data/android_timer_alarm.dart';
import 'package:mismetas/features/timer/data/bundled_sound_player.dart';
import 'package:mismetas/features/timer/data/timer_repository_impl.dart';
import 'package:mismetas/features/timer/domain/timer_alarm.dart';
import 'package:mismetas/features/timer/domain/timer_repository.dart';
import 'package:mismetas/features/timer/domain/timer_use_cases.dart';
import 'package:mismetas/features/timer/presentation/focus_sound_cubit.dart';
import 'package:mismetas/features/timer/presentation/timer_bloc.dart';
import 'package:mismetas/features/today/domain/welcome_back.dart';
import 'package:mismetas/features/today/presentation/today_bloc.dart';
import 'package:path_provider/path_provider.dart';

const _apiUrl = String.fromEnvironment(
  'MISMETAS_API_URL',
  defaultValue: 'http://localhost:8080',
);

/// Identificador público del cliente web de Google. Vacío: sin Google (S-40).
const _googleClientId = String.fromEnvironment('MISMETAS_GOOGLE_CLIENT_ID');

Dio _newDio() => Dio(
  BaseOptions(
    baseUrl: _apiUrl,
    contentType: Headers.jsonContentType,
    connectTimeout: const Duration(seconds: 10),
    sendTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
  ),
);

Future<String> _timeZone() async =>
    (await FlutterTimezone.getLocalTimezone()).identifier;

@module
abstract class AppModule {
  @lazySingleton
  KeyValueStore get store => const SecureKeyValueStore(FlutterSecureStorage());

  @lazySingleton
  TokenStore tokenStore(KeyValueStore store) => TokenStore(store);

  @lazySingleton
  AuthApi get authApi => AuthApi(_newDio());

  @lazySingleton
  SessionManager sessions(AuthApi api, TokenStore store) =>
      SessionManager(api, store, DateTime.now);

  /// Cliente con la sesión iniciada.
  @lazySingleton
  Dio securedDio(SessionManager sessions) {
    final dio = _newDio();
    dio.interceptors.add(AuthInterceptor(sessions, dio));
    return dio;
  }

  @lazySingleton
  AuthRepository authRepository(
    AuthApi api,
    Dio secured,
    TokenStore store,
    SessionManager sessions,
  ) => AuthRepositoryImpl(
    api,
    AccountApi(secured),
    store,
    sessions,
    _timeZone,
    google: _googleClientId.isEmpty ? null : GoogleTokens(_googleClientId).call,
  );

  @lazySingleton
  AuthUseCases authUseCases(AuthRepository repository, LocalData local) =>
      AuthUseCases(repository, local);

  @lazySingleton
  PhotoFiles get photoFiles => PhotoFiles(
    () async =>
        Directory('${(await getApplicationSupportDirectory()).path}/fotos'),
  );

  @lazySingleton
  LocalData localData(AppDatabase database, PhotoFiles files) =>
      LocalDataImpl(database, files);

  @lazySingleton
  PhotoUseCases photoUseCases(
    AppDatabase database,
    PhotoFiles files,
    Dio secured,
  ) => PhotoUseCases(
    PhotosRepositoryImpl(
      database,
      files,
      secured,
      pick: pickPhonePhoto,
      newId: newUuidV7,
    ),
  );

  @injectable
  ThemeCubit themeCubit(PreferencesRepository preferences) =>
      ThemeCubit(ThemeUseCases(preferences));

  @lazySingleton
  GoalLimit goalLimit(PreferencesRepository preferences) =>
      GoalLimit(preferences);

  @injectable
  PhraseCubit phraseCubit(PreferencesRepository preferences) =>
      PhraseCubit(PhraseUseCases(preferences));

  /// Se abre en segundo plano, con la primera consulta.
  @lazySingleton
  AppDatabase get database => AppDatabase(
    LazyDatabase(() async {
      final folder = await getApplicationSupportDirectory();
      return NativeDatabase.createInBackground(
        File('${folder.path}/mismetas.sqlite'),
      );
    }),
  );

  @lazySingleton
  GoalsRepository goalsRepository(AppDatabase database) =>
      GoalsRepositoryImpl(database, newUuidV7, DateTime.now);

  @lazySingleton
  GoalUseCases goalUseCases(GoalsRepository repository) =>
      GoalUseCases(repository, newUuidV7, DateTime.now);

  @lazySingleton
  AreasRepository areasRepository(AppDatabase database) =>
      AreasRepositoryImpl(database, newUuidV7);

  @lazySingleton
  AreaUseCases areaUseCases(AreasRepository repository) =>
      AreaUseCases(repository, newUuidV7);

  @lazySingleton
  JournalRepository journalRepository(AppDatabase database) =>
      JournalRepositoryImpl(database, newUuidV7);

  @lazySingleton
  JournalUseCases journalUseCases(JournalRepository repository) =>
      JournalUseCases(repository, newUuidV7, DateTime.now);

  @lazySingleton
  PlannerRepository plannerRepository(AppDatabase database) =>
      PlannerRepositoryImpl(database, newUuidV7);

  @lazySingleton
  PlannerUseCases plannerUseCases(PlannerRepository repository) =>
      PlannerUseCases(repository, newUuidV7, DateTime.now);

  @lazySingleton
  CompanionRepository companionRepository(Dio secured) =>
      CompanionRepositoryImpl(secured);

  @lazySingleton
  CompanionStore companionStore(AppDatabase database) =>
      CompanionStoreImpl(database);

  @lazySingleton
  CompanionUseCases companionUseCases(
    CompanionRepository repository,
    CompanionStore store,
    GoalUseCases goals,
  ) => CompanionUseCases(repository, store, goals);

  @lazySingleton
  ProgressRepository progressRepository(AppDatabase database) =>
      ProgressRepositoryImpl(database, newUuidV7);

  @lazySingleton
  ProgressUseCases progressUseCases(ProgressRepository repository) =>
      ProgressUseCases(repository, newUuidV7, DateTime.now);

  @injectable
  ProgressCubit progressCubit(ProgressUseCases useCases) =>
      ProgressCubit(useCases);

  @lazySingleton
  CoachRepository coachRepository(Dio secured) => CoachRepositoryImpl(secured);

  @injectable
  CoachBloc coachBloc(CoachRepository repository, GoalUseCases goals) =>
      CoachBloc(CoachUseCases(repository), goals);

  @lazySingleton
  SyncRepository syncRepository(
    AppDatabase database,
    Dio secured,
    PhotoFiles files,
  ) => SyncRepositoryImpl(
    database,
    SyncApi(secured),
    files,
    online: Connectivity().onConnectivityChanged.map(
      (networks) => !networks.contains(ConnectivityResult.none),
    ),
    timeZone: _timeZone,
    newId: newUuidV7,
    now: DateTime.now,
  );

  @lazySingleton
  RemindersRepository remindersRepository(AppDatabase database) =>
      RemindersRepositoryImpl(database, newUuidV7);

  @lazySingleton
  PhoneNotifications get phoneNotifications =>
      PhoneNotifications(AndroidFlutterLocalNotificationsPlugin());

  @lazySingleton
  PhoneReminders phoneReminders(PhoneNotifications notifications) =>
      AndroidReminders(notifications);

  @lazySingleton
  TimerRepository timerRepository(AppDatabase database) =>
      TimerRepositoryImpl(database);

  @lazySingleton
  TimerAlarm timerAlarm(PhoneNotifications notifications) =>
      AndroidTimerAlarm(notifications, DateTime.now);

  @injectable
  FocusSoundCubit focusSoundCubit(TimerRepository repository) =>
      FocusSoundCubit(repository, BundledSoundPlayer());

  @injectable
  TimerBloc timerBloc(
    TimerRepository repository,
    GoalUseCases goals,
    TimerAlarm alarm,
  ) => TimerBloc(TimerUseCases(repository, goals, alarm, DateTime.now));

  @lazySingleton
  ReminderUseCases reminderUseCases(
    RemindersRepository repository,
    GoalsRepository goals,
    PlannerRepository planner,
    PhoneReminders phone,
  ) => ReminderUseCases(repository, goals, planner, phone, DateTime.now);

  @injectable
  RemindersCubit remindersCubit(ReminderUseCases reminders) =>
      RemindersCubit(reminders);

  @injectable
  SyncCubit syncCubit(SyncRepository repository) =>
      SyncCubit(SyncUseCases(repository));

  @injectable
  TodayBloc todayBloc(GoalUseCases goals, PreferencesRepository preferences) =>
      TodayBloc(goals, WelcomeBack(preferences), DateTime.now);

  @injectable
  GuideCubit guideCubit(
    PreferencesRepository preferences,
    GoalsRepository goals,
    SyncRepository sync,
  ) => GuideCubit(Guide(preferences, goals, sync));

  @lazySingleton
  PreferencesRepository preferences(AppDatabase database) =>
      PreferencesRepositoryImpl(database);

  @injectable
  AuthBloc authBloc(AuthUseCases auth) => AuthBloc(auth);
}

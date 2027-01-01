import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/app.dart';
import 'package:mismetas/app/injection.dart';
import 'package:mismetas/features/auth/domain/auth_repository.dart';
import 'package:mismetas/features/auth/domain/local_data.dart';
import 'package:mismetas/features/coach/domain/coach.dart';
import 'package:mismetas/features/companion/domain/companion_use_cases.dart';
import 'package:mismetas/features/goals/domain/area_use_cases.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/goals/domain/goals_repository.dart';
import 'package:mismetas/features/goals/domain/photos.dart';
import 'package:mismetas/features/journal/domain/journal_use_cases.dart';
import 'package:mismetas/features/planner/domain/planner_use_cases.dart';
import 'package:mismetas/features/progress/domain/progress_use_cases.dart';
import 'package:mismetas/features/reminders/domain/reminder_use_cases.dart';
import 'package:mismetas/features/settings/domain/preferences_repository.dart';
import 'package:mismetas/features/sync/domain/sync_repository.dart';
import 'package:mismetas/features/timer/domain/timer_alarm.dart';
import 'package:mismetas/features/timer/domain/timer_repository.dart';
import 'package:mismetas/features/timer/domain/timer_use_cases.dart';
import 'package:mismetas/features/timer/presentation/focus_sound_cubit.dart';
import 'package:mismetas/features/timer/presentation/timer_bloc.dart';
import 'package:mismetas/features/today/domain/welcome_back.dart';
import 'package:mismetas/features/today/presentation/today_bloc.dart';

import 'fake_areas.dart';
import 'fake_auth_repository.dart';
import 'fake_coach.dart';
import 'fake_companion.dart';
import 'fake_goals_repository.dart';
import 'fake_journal.dart';
import 'fake_local_data.dart';
import 'fake_photos.dart';
import 'fake_planner.dart';
import 'fake_preferences.dart';
import 'fake_progress_repository.dart';
import 'fake_reminders.dart';
import 'fake_sync_repository.dart';
import 'fake_timer.dart';

final viernes = DateTime(2026, 12, 25, 10);

/// Abre la app completa con la sesión iniciada y datos en memoria.
Future<void> pumpApp(
  WidgetTester tester,
  FakeGoalsRepository goals, {
  DateTime Function()? now,
  FakePreferences? preferences,
  FakeLocalData? local,
  FakeSyncRepository? sync,
  FakePhoneReminders? phoneReminders,
  FakeReminders? reminders,
  FakePhotos? photos,
  FakeCoach? coach,
  FakeCompanion? companion,
  FakeCompanionStore? companionStore,
  FakeProgressRepository? progress,
  FakeAreas? areas,
  FakePlanner? planner,
  FakeTimerRepository? timer,
  FakeTimerAlarm? alarm,
  FakeSoundPlayer? sound,
  FakeJournal? journal,
}) async {
  final reloj = now ?? () => viernes;
  useFakes(
    goals: goals,
    now: reloj,
    auth: FakeAuthRepository()..session = true,
    preferences: preferences,
    local: local,
    sync: sync,
    phoneReminders: phoneReminders,
    reminders: reminders,
    photos: photos,
    coach: coach,
    companion: companion,
    companionStore: companionStore,
    progress: progress,
    areas: areas,
    planner: planner,
    timer: timer,
    alarm: alarm,
    sound: sound,
    journal: journal,
  );
  addTearDown(getIt.reset);
  await tester.pumpWidget(const MisMetasApp());
  await tester.pumpAndSettle();
}

void useFakes({
  required FakeGoalsRepository goals,
  required FakeAuthRepository auth,
  DateTime Function() now = DateTime.now,
  FakePreferences? preferences,
  FakeLocalData? local,
  FakeSyncRepository? sync,
  FakePhoneReminders? phoneReminders,
  FakeReminders? reminders,
  FakePhotos? photos,
  FakeCoach? coach,
  FakeCompanion? companion,
  FakeCompanionStore? companionStore,
  FakeProgressRepository? progress,
  FakeAreas? areas,
  FakePlanner? planner,
  FakeTimerRepository? timer,
  FakeTimerAlarm? alarm,
  FakeSoundPlayer? sound,
  FakeJournal? journal,
}) {
  configureDependencies();
  final phone = preferences ?? FakePreferences();
  final plans = planner ?? FakePlanner();
  var next = 0;
  getIt
    ..allowReassignment = true
    ..registerSingleton<AuthRepository>(auth)
    ..registerSingleton<LocalData>(local ?? FakeLocalData())
    ..registerSingleton<GoalsRepository>(goals)
    ..registerSingleton<ReminderUseCases>(
      ReminderUseCases(
        reminders ?? FakeReminders(),
        goals,
        plans,
        phoneReminders ?? FakePhoneReminders(),
        now,
      ),
    )
    ..registerSingleton<AreaUseCases>(
      AreaUseCases(areas ?? FakeAreas(), () => 'area-${++next}'),
    )
    ..registerSingleton<PlannerUseCases>(
      PlannerUseCases(plans, () => 'plan-${++next}', now),
    )
    ..registerSingleton<JournalUseCases>(
      JournalUseCases(journal ?? FakeJournal(), () => 'diario-${++next}', now),
    )
    ..registerSingleton<PhotoUseCases>(PhotoUseCases(photos ?? FakePhotos()))
    ..registerSingleton<CoachRepository>(coach ?? FakeCoach())
    ..registerSingleton<SyncRepository>(sync ?? FakeSyncRepository())
    ..registerSingleton<GoalUseCases>(
      GoalUseCases(goals, () => 'nueva-${++next}', now),
    )
    ..registerSingleton<CompanionUseCases>(
      CompanionUseCases(
        companion ?? FakeCompanion(),
        companionStore ?? FakeCompanionStore(),
        getIt(),
      ),
    )
    ..registerSingleton<ProgressUseCases>(
      ProgressUseCases(
        progress ?? FakeProgressRepository(goals),
        () => 'nuevo-${++next}',
        now,
      ),
    )
    ..registerSingleton<TimerRepository>(timer ?? FakeTimerRepository())
    ..registerSingleton<TimerAlarm>(alarm ?? FakeTimerAlarm())
    ..registerFactory<FocusSoundCubit>(
      () => FocusSoundCubit(getIt(), sound ?? FakeSoundPlayer()),
    )
    ..registerFactory<TimerBloc>(
      () => TimerBloc(TimerUseCases(getIt(), getIt(), getIt(), now)),
    )
    ..registerSingleton<PreferencesRepository>(phone)
    ..registerFactory<TodayBloc>(
      () => TodayBloc(getIt(), WelcomeBack(phone), now),
    );
}

/// Abre el formulario de una meta desde «+».
Future<void> nuevaMeta(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Agregar'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Meta'));
  await tester.pumpAndSettle();
}

/// Baja por la pantalla hasta [what], aunque todavía no esté construido.
Future<void> scrollTo(WidgetTester tester, Finder what) async {
  await tester.scrollUntilVisible(
    what,
    200,
    scrollable: find.byType(Scrollable).last,
  );
  await tester.ensureVisible(what);
  await tester.pumpAndSettle();
}

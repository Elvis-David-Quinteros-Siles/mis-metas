import 'package:bloc_test/bloc_test.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/today/domain/welcome_back.dart';
import 'package:mismetas/features/today/presentation/today_bloc.dart';

import '../../support/fake_goals_repository.dart';
import '../../support/fake_preferences.dart';
import '../../support/goals.dart';

void main() {
  final hoy = d('2026-12-25');
  late FakeGoalsRepository repositorio;
  late DateTime ahora;
  late FakePreferences preferencias;

  setUp(() {
    ahora = DateTime(2026, 12, 25, 10);
    preferencias = FakePreferences();
    repositorio = FakeGoalsRepository([TrackedGoal(goalOf(), const {})]);
  });

  TodayBloc crear([DateTime Function()? reloj]) {
    final now = reloj ?? () => ahora;
    return TodayBloc(
      GoalUseCases(repositorio, () => 'nuevo', now),
      WelcomeBack(preferencias),
      now,
    );
  }

  TodayReady listo(TodayState estado) => estado as TodayReady;

  blocTest<TodayBloc, TodayState>(
    'rf04 sin metas muestra el estado vacío',
    setUp: () => repositorio = FakeGoalsRepository(),
    build: crear,
    act: (bloc) => bloc.add(const TodayStarted()),
    expect: () => [const TodayEmpty()],
  );

  blocTest<TodayBloc, TodayState>(
    'rf04.2 un toque marca y otro desmarca',
    build: crear,
    act: (bloc) async {
      bloc.add(const TodayStarted());
      await pumpEventQueue();
      bloc.add(const GoalToggled('meta-1'));
      await pumpEventQueue();
      bloc.add(const GoalToggled('meta-1'));
    },
    verify: (bloc) {
      expect(repositorio.goals.single.statuses[hoy], CheckInStatus.none);
      expect(listo(bloc.state).plan.done, 0);
    },
    expect: () => [
      isA<TodayReady>().having((s) => s.plan.done, 'hechas', 0),
      isA<TodayReady>().having((s) => s.plan.done, 'hechas', 1),
      isA<TodayReady>().having((s) => s.plan.done, 'hechas', 0),
    ],
  );

  blocTest<TodayBloc, TodayState>(
    'rf04.5 se corrige un día anterior sin tocar hoy',
    build: crear,
    act: (bloc) async {
      bloc
        ..add(const TodayStarted())
        ..add(DaySelected(d('2026-12-20')))
        ..add(const GoalToggled('meta-1'));
    },
    verify: (bloc) {
      expect(repositorio.goals.single.statuses, {
        d('2026-12-20'): CheckInStatus.done,
      });
      expect(listo(bloc.state).plan.date, d('2026-12-20'));
      expect(listo(bloc.state).isToday, isFalse);
    },
  );

  blocTest<TodayBloc, TodayState>(
    'rf04.5 no se elige un día futuro ni uno demasiado antiguo',
    build: crear,
    act: (bloc) => bloc
      ..add(const TodayStarted())
      ..add(DaySelected(d('2026-12-26')))
      ..add(DaySelected(d('2026-12-18'))),
    verify: (bloc) => expect(listo(bloc.state).plan.date, hoy),
  );

  blocTest<TodayBloc, TodayState>(
    'rf04 si no se pudo guardar, avisa una vez',
    build: crear,
    act: (bloc) async {
      bloc.add(const TodayStarted());
      await pumpEventQueue();
      repositorio.nextFailure = GoalFailure.storage;
      bloc.add(const GoalToggled('meta-1'));
    },
    skip: 1,
    expect: () => [
      isA<TodayReady>().having((s) => s.failure, 'fallo', GoalFailure.storage),
      isA<TodayReady>().having((s) => s.failure, 'fallo', isNull),
    ],
  );

  test('rf04.6 a medianoche pasa al nuevo día', () {
    fakeAsync((async) {
      final inicio = DateTime(2026, 12, 25, 23, 59, 30);
      final bloc = crear(() => inicio.add(async.elapsed));
      bloc.add(const TodayStarted());
      async.elapse(const Duration(seconds: 29));
      expect(listo(bloc.state).plan.date, hoy);
      async.elapse(const Duration(seconds: 2));
      expect(listo(bloc.state).plan.date, d('2026-12-26'));
      expect(listo(bloc.state).isToday, isTrue);
      async.elapse(const Duration(days: 1));
      expect(listo(bloc.state).plan.date, d('2026-12-27'));
      bloc.close();
      async.flushMicrotasks();
      expect(async.pendingTimers, isEmpty);
    });
  });

  blocTest<TodayBloc, TodayState>(
    'rf04.6 al volver a la app comprueba el día',
    build: crear,
    act: (bloc) async {
      bloc
        ..add(const TodayStarted())
        ..add(DaySelected(d('2026-12-20')));
      await pumpEventQueue();
      ahora = DateTime(2026, 12, 28, 8);
      bloc.add(const TodayResumed());
    },
    verify: (bloc) => expect(listo(bloc.state).plan.date, d('2026-12-28')),
  );

  for (final (dias, vuelve) in [
    (1, false),
    (2, false),
    (3, true),
    (20, true),
  ]) {
    blocTest<TodayBloc, TodayState>(
      'rf11.1 $dias días después de la última apertura',
      setUp: () => preferencias.opening = hoy.addDays(-dias),
      build: crear,
      act: (bloc) => bloc.add(const TodayStarted()),
      verify: (bloc) {
        expect(
          listo(bloc.state).suggestion?.goal.id,
          vuelve ? 'meta-1' : isNull,
        );
        expect(preferencias.opening, hoy);
      },
    );
  }

  blocTest<TodayBloc, TodayState>(
    'rf11.1 sugiere primero una meta en rescate',
    setUp: () {
      preferencias.opening = d('2026-12-20');
      repositorio = FakeGoalsRepository([
        TrackedGoal(goalOf(id: 'nueva', createdOn: '2026-12-25'), const {}),
        TrackedGoal(goalOf(id: 'rescate'), const {}),
      ]);
    },
    build: crear,
    act: (bloc) => bloc.add(const TodayStarted()),
    verify: (bloc) => expect(listo(bloc.state).suggestion?.goal.id, 'rescate'),
  );

  blocTest<TodayBloc, TodayState>(
    'rf11.1 al marcar la sugerida se ven todas',
    setUp: () => preferencias.opening = d('2026-12-20'),
    build: crear,
    act: (bloc) async {
      bloc.add(const TodayStarted());
      await pumpEventQueue();
      bloc.add(const GoalToggled('meta-1'));
    },
    verify: (bloc) {
      expect(listo(bloc.state).suggestion, isNull);
      expect(listo(bloc.state).plan.done, 1);
    },
  );

  blocTest<TodayBloc, TodayState>(
    'rf11.1 también al volver a una app que seguía abierta',
    build: crear,
    act: (bloc) async {
      bloc.add(const TodayStarted());
      await pumpEventQueue();
      ahora = DateTime(2026, 12, 28, 8);
      bloc.add(const TodayResumed());
    },
    verify: (bloc) => expect(listo(bloc.state).suggestion, isNotNull),
  );

  blocTest<TodayBloc, TodayState>(
    'rf04.3 registra la versión mínima',
    setUp: () => repositorio = FakeGoalsRepository([
      TrackedGoal(goalOf(minimalVersion: '1 página'), const {}),
    ]),
    build: crear,
    act: (bloc) async {
      bloc.add(const TodayStarted());
      await pumpEventQueue();
      bloc.add(const MinimalRecorded('meta-1'));
    },
    verify: (bloc) {
      expect(repositorio.goals.single.statuses[hoy], CheckInStatus.minimal);
      expect(listo(bloc.state).plan.isComplete, isTrue);
    },
  );
}

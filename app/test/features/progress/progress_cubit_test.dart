import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/progress/domain/challenge.dart';
import 'package:mismetas/features/progress/domain/progress_use_cases.dart';
import 'package:mismetas/features/progress/presentation/progress_cubit.dart';

import '../../support/fake_goals_repository.dart';
import '../../support/fake_progress_repository.dart';
import '../../support/goals.dart';

void main() {
  final hoy = d('2026-12-25');
  late FakeGoalsRepository metas;
  late FakeProgressRepository progreso;
  late ProgressCubit cubit;

  setUp(() {
    metas = FakeGoalsRepository([
      TrackedGoal(goalOf(), {
        for (var atras = 0; atras < 21; atras++)
          hoy.addDays(-atras): CheckInStatus.done,
      }),
    ]);
    progreso = FakeProgressRepository(
      metas,
      challenges: [
        Challenge(
          id: 'reto-1',
          goalId: 'meta-1',
          days: 21,
          startedOn: d('2026-12-01'),
        ),
      ],
    );
    cubit = ProgressCubit(
      ProgressUseCases(progreso, () => 'id', () => DateTime(2026, 12, 25)),
    );
    addTearDown(cubit.close);
  });

  test('rf19.5 si no se pudo guardar el final, se intenta otra vez', () async {
    progreso.nextFailure = GoalFailure.storage;
    cubit.start();
    await pumpEventQueue();
    expect(cubit.state.celebrations, isEmpty);
    expect(progreso.challenges.single.isActive, isTrue);

    await progreso.forgetPreviousAchievements();
    await pumpEventQueue();
    expect(cubit.state.celebrations, hasLength(1));
    expect(progreso.challenges.single.isActive, isFalse);
  });

  test('rnf05 al cerrar sesión no queda nada de la cuenta anterior', () async {
    cubit.start();
    await pumpEventQueue();
    expect(cubit.state.progress.allGoals, isNotEmpty);
    cubit.stop();
    expect(cubit.state, const ProgressState());
    await progreso.forgetPreviousAchievements();
    await pumpEventQueue();
    expect(cubit.state, const ProgressState());
  });
}

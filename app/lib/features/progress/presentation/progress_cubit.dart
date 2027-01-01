import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';
import 'package:mismetas/features/progress/domain/achievement.dart';
import 'package:mismetas/features/progress/domain/challenge.dart';
import 'package:mismetas/features/progress/domain/progress.dart';
import 'package:mismetas/features/progress/domain/progress_use_cases.dart';
import 'package:mismetas/features/progress/domain/reward.dart';

sealed class Celebration extends Equatable {
  const Celebration();

  String get goalId;
}

final class AchievementCelebration extends Celebration {
  const AchievementCelebration(this.achievement);

  final AchievementKey achievement;

  @override
  String get goalId => achievement.goalId;

  @override
  List<Object?> get props => [achievement];
}

final class ChallengeCelebration extends Celebration {
  const ChallengeCelebration(this.challenge);

  final Challenge challenge;

  @override
  String get goalId => challenge.goalId;

  @override
  List<Object?> get props => [challenge];
}

/// Llegó al valor final de «Subir poco a poco» (RF-29.5).
final class RampCelebration extends Celebration {
  const RampCelebration(this.goalId, this.measure);

  @override
  final String goalId;
  final GoalMeasure measure;

  @override
  List<Object?> get props => [goalId, measure];
}

final class ProgressState extends Equatable {
  const ProgressState({
    this.progress = const Progress(),
    this.celebrations = const [],
  });

  final Progress progress;

  /// Lo que falta mostrar, en orden.
  final List<Celebration> celebrations;

  @override
  List<Object?> get props => [progress, celebrations];
}

/// La planta, los logros, los premios y los retos mientras hay una sesión.
class ProgressCubit extends Cubit<ProgressState> {
  ProgressCubit(this._useCases) : super(const ProgressState());

  final ProgressUseCases _useCases;
  StreamSubscription<Progress>? _changes;

  /// Lo que ya se empezó a guardar: puede llegar otro cambio antes de terminar.
  final _celebrated = <AchievementKey>{};
  final _finishing = <String>{};

  void start() => _changes ??= _useCases.watch().listen(_onChange);

  void stop() {
    _halt();
    emit(const ProgressState());
  }

  void _onChange(Progress progress) {
    final reached = [
      for (final achievement in progress.toCelebrate)
        if (_celebrated.add(achievement.key)) achievement.key,
    ];
    emit(
      ProgressState(
        progress: progress,
        celebrations: [
          ...state.celebrations,
          ...reached.map(AchievementCelebration.new),
        ],
      ),
    );
    // Se guarda antes de mostrarla: nunca se celebra dos veces (RF-18.4).
    if (reached.isNotEmpty) unawaited(_useCases.markCelebrated(reached));
    for (final challenge in progress.completed) {
      if (_finishing.add(challenge.id)) unawaited(_finish(challenge));
    }
  }

  Future<void> _finish(Challenge challenge) async {
    final result = await _useCases.finishChallenge(challenge);
    if (_changes == null) return;
    switch (result) {
      case Ok():
        emit(
          ProgressState(
            progress: state.progress,
            celebrations: [
              ...state.celebrations,
              ChallengeCelebration(challenge),
            ],
          ),
        );
      case Err():
        // Se intenta otra vez con el próximo cambio.
        _finishing.remove(challenge.id);
    }
  }

  void celebrate(Celebration celebration) =>
      _keep([...state.celebrations, celebration]);

  /// Pasa a la siguiente celebración.
  void celebrationSeen() => _keep(state.celebrations.skip(1));

  /// La persona cerró la pantalla.
  void celebrationsClosed() => _keep(const []);

  void _keep(Iterable<Celebration> celebrations) => emit(
    ProgressState(progress: state.progress, celebrations: [...celebrations]),
  );

  Future<Result<void, GoalFailure>> startChallenge(
    String goalId,
    int days,
    String reward,
  ) => _useCases.startChallenge(goalId, days, reward: reward);

  Future<Result<void, GoalFailure>> leaveChallenge(Challenge challenge) =>
      _useCases.leaveChallenge(challenge);

  Future<Result<void, GoalFailure>> saveAchievementReward(
    AchievementKey achievement,
    String text,
  ) => _useCases.saveAchievementReward(achievement, text);

  Future<Result<void, GoalFailure>> saveChallengeReward(
    Challenge challenge,
    String text,
  ) => _useCases.saveChallengeReward(challenge, text);

  Future<Result<void, GoalFailure>> removeReward(Reward reward) =>
      _useCases.removeReward(reward);

  Future<Result<void, GoalFailure>> enjoy(Reward reward) =>
      _useCases.enjoy(reward);

  Future<void> forgetPreviousAchievements() =>
      _useCases.forgetPreviousAchievements();

  void _halt() {
    unawaited(_changes?.cancel());
    _changes = null;
    _celebrated.clear();
    _finishing.clear();
  }

  @override
  Future<void> close() {
    _halt();
    return super.close();
  }
}

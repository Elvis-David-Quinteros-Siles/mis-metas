import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';

final class PauseAllState extends Equatable {
  const PauseAllState({this.active = 0, this.paused = 0});

  final int active;
  final int paused;

  bool get canPause => active > 0;

  /// Solo cuando descansan todas: las demás se reanudan una por una.
  bool get canResume => active == 0 && paused > 0;

  @override
  List<Object?> get props => [active, paused];
}

/// «Pausar todas» (RF-26.2).
class PauseAllCubit extends Cubit<PauseAllState> {
  PauseAllCubit(this._goals) : super(const PauseAllState()) {
    _changes = _goals.watchGoals().listen((goals) {
      final paused = goals
          .where((g) => g.goal.pauseAt(_goals.today) != null)
          .length;
      emit(PauseAllState(active: goals.length - paused, paused: paused));
    }, onError: (Object _) => emit(const PauseAllState()));
  }

  final GoalUseCases _goals;
  late final StreamSubscription<void> _changes;

  LocalDate get today => _goals.today;

  /// Falso si no se pudo guardar.
  Future<bool> pauseAll(LocalDate? until) async =>
      await _goals.pauseAll(until: until) is Ok;

  Future<bool> resumeAll() async => await _goals.resumeAll() is Ok;

  @override
  Future<void> close() async {
    await _changes.cancel();
    return super.close();
  }
}

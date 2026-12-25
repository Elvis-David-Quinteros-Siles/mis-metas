import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';

sealed class TrashState extends Equatable {
  const TrashState();

  @override
  List<Object?> get props => [];
}

final class TrashLoading extends TrashState {
  const TrashLoading();
}

final class TrashEmpty extends TrashState {
  const TrashEmpty();
}

final class TrashError extends TrashState {
  const TrashError();
}

final class TrashReady extends TrashState {
  const TrashReady(this.goals);

  /// Cada meta con los días que quedan para recuperarla.
  final List<(Goal, int)> goals;

  @override
  List<Object?> get props => [goals];
}

class TrashCubit extends Cubit<TrashState> {
  TrashCubit(this._goals) : super(const TrashLoading()) {
    _changes = _goals.watchDeleted().listen(
      (goals) => emit(
        goals.isEmpty
            ? const TrashEmpty()
            : TrashReady([for (final g in goals) (g, _goals.daysLeft(g))]),
      ),
      onError: (Object _) => emit(const TrashError()),
    );
  }

  final GoalUseCases _goals;
  late final StreamSubscription<List<Goal>> _changes;

  /// Falso si no se pudo recuperar.
  Future<bool> restore(String id) async => await _goals.restore(id) is Ok;

  @override
  Future<void> close() async {
    await _changes.cancel();
    return super.close();
  }
}

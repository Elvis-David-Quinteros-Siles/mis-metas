import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';

sealed class GoalDetailState extends Equatable {
  const GoalDetailState();

  @override
  List<Object?> get props => [];
}

final class GoalDetailLoading extends GoalDetailState {
  const GoalDetailLoading();
}

final class GoalDetailReady extends GoalDetailState {
  const GoalDetailReady(this.goal, this.today);

  final TrackedGoal goal;
  final LocalDate today;

  @override
  List<Object?> get props => [goal, today];
}

final class GoalDetailGone extends GoalDetailState {
  const GoalDetailGone();
}

class GoalDetailCubit extends Cubit<GoalDetailState> {
  GoalDetailCubit(GoalUseCases goals, String id)
    : super(const GoalDetailLoading()) {
    _changes = goals.watchGoals().listen((all) {
      final goal = all.where((g) => g.goal.id == id).firstOrNull;
      emit(
        goal == null
            ? const GoalDetailGone()
            : GoalDetailReady(goal, goals.today),
      );
    }, onError: (Object _) => emit(const GoalDetailGone()));
  }

  late final StreamSubscription<List<TrackedGoal>> _changes;

  @override
  Future<void> close() async {
    await _changes.cancel();
    return super.close();
  }
}

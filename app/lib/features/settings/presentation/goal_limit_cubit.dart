import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/settings/domain/goal_limit.dart';

class GoalLimitCubit extends Cubit<int> {
  GoalLimitCubit(this._limits) : super(GoalUseCases.manyGoals) {
    unawaited(_load());
  }

  final GoalLimit _limits;

  Future<void> _load() async {
    final limit = await _limits.read();
    if (!isClosed) emit(limit);
  }

  Future<void> choose(int limit) async {
    if (!GoalLimit.allows(limit)) return;
    emit(limit);
    await _limits.save(limit);
  }
}

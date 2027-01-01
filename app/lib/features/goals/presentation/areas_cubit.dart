import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/area.dart';
import 'package:mismetas/features/goals/domain/area_use_cases.dart';
import 'package:mismetas/features/goals/domain/areas_repository.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';

final class AreasState extends Equatable {
  const AreasState({this.areas = const [], this.goals = const {}});

  final List<Area> areas;

  /// Cuántas metas tiene cada área, por su id.
  final Map<String, int> goals;

  bool get canAdd => areas.length < Area.maxAreas;

  /// El primer estilo que no usa otra área.
  int get freeStyle {
    final used = {for (final area in areas) area.style};
    for (var style = 0; style < Area.styles; style++) {
      if (!used.contains(style)) return style;
    }
    return 0;
  }

  AreasState copyWith({List<Area>? areas, Map<String, int>? goals}) =>
      AreasState(areas: areas ?? this.areas, goals: goals ?? this.goals);

  @override
  List<Object?> get props => [areas, goals];
}

class AreasCubit extends Cubit<AreasState> {
  AreasCubit(this._areas, GoalUseCases goals) : super(const AreasState()) {
    _areaChanges = _areas.watch().listen(
      (areas) => emit(state.copyWith(areas: areas)),
      onError: (Object _) {},
    );
    _goalChanges = goals.watchGoals().listen((goals) {
      final counts = <String, int>{};
      for (final g in goals) {
        if (g.goal.details.areaId case final id?) {
          counts[id] = (counts[id] ?? 0) + 1;
        }
      }
      emit(state.copyWith(goals: counts));
    }, onError: (Object _) {});
  }

  final AreaUseCases _areas;
  late final StreamSubscription<void> _areaChanges;
  late final StreamSubscription<void> _goalChanges;

  /// Sin [area], crea una.
  Future<Result<Area, AreaFailure>> save(Area? area, String name, int style) =>
      area == null
      ? _areas.create(name, style)
      : _areas.edit(area, name, style);

  /// Falso si no se pudo guardar.
  Future<bool> remove(Area area) async => await _areas.remove(area) is Ok;

  @override
  Future<void> close() async {
    await _areaChanges.cancel();
    await _goalChanges.cancel();
    return super.close();
  }
}

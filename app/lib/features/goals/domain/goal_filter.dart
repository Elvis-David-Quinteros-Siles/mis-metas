import 'package:equatable/equatable.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';

/// Lo que se busca en «Mis metas» (RF-25.4, RF-25.5). Nulo es «cualquiera».
final class GoalFilter extends Equatable {
  const GoalFilter({this.query = '', this.areaId, this.dayPart, this.paused});

  /// En [areaId], las que no tienen área.
  static const noArea = '';

  final String query;
  final String? areaId;
  final DayPart? dayPart;
  final bool? paused;

  bool get isEmpty => this == const GoalFilter();

  GoalFilter copyWith({
    String? query,
    String? Function()? areaId,
    DayPart? Function()? dayPart,
    bool? Function()? paused,
  }) => GoalFilter(
    query: query ?? this.query,
    areaId: areaId == null ? this.areaId : areaId(),
    dayPart: dayPart == null ? this.dayPart : dayPart(),
    paused: paused == null ? this.paused : paused(),
  );

  /// [areas] son las que existen: un área quitada es no tener (RF-25.2).
  List<Goal> apply(
    Iterable<Goal> goals, {
    required Set<String> areas,
    required LocalDate today,
  }) {
    final wanted = _plain(query.trim());
    return [
      for (final goal in goals)
        if (_matches(goal, areas, today) &&
            _plain(goal.details.text).contains(wanted))
          goal,
    ];
  }

  bool _matches(Goal goal, Set<String> areas, LocalDate today) {
    final own = goal.details.areaId;
    return (areaId == null || areaId == (areas.contains(own) ? own : noArea)) &&
        (dayPart == null || dayPart == goal.details.dayPart) &&
        (paused == null || paused == (goal.pauseAt(today) != null));
  }

  /// Sin mayúsculas ni tildes, también si la tilde va como carácter aparte.
  static String _plain(String text) => text
      .toLowerCase()
      .replaceAll(_marks, '')
      .replaceAllMapped(_accented, (m) => _letters[m[0]]!);

  static final _marks = RegExp('[\u0300-\u036f]');
  static const _letters = {
    'á': 'a', 'à': 'a', 'ä': 'a', 'â': 'a', 'ã': 'a', //
    'é': 'e', 'è': 'e', 'ë': 'e', 'ê': 'e',
    'í': 'i', 'ì': 'i', 'ï': 'i', 'î': 'i',
    'ó': 'o', 'ò': 'o', 'ö': 'o', 'ô': 'o', 'õ': 'o',
    'ú': 'u', 'ù': 'u', 'ü': 'u', 'û': 'u', 'ñ': 'n', 'ç': 'c',
  };
  static final _accented = RegExp('[${_letters.keys.join()}]');

  @override
  List<Object?> get props => [query, areaId, dayPart, paused];

  @override
  bool get stringify => false;
}

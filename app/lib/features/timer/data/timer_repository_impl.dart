import 'dart:convert';

import 'package:mismetas/core/database/app_database.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/timer/domain/focus_sound.dart';
import 'package:mismetas/features/timer/domain/goal_timer.dart';
import 'package:mismetas/features/timer/domain/timer_repository.dart';

class TimerRepositoryImpl implements TimerRepository {
  const TimerRepositoryImpl(this._database);

  final AppDatabase _database;

  @override
  Future<GoalTimer?> current() async {
    final value = await _database.readState(StateKey.timer);
    if (value == null) return null;
    final json = jsonDecode(value) as Map<String, Object?>;
    final since = json['runningSince'] as int?;
    return GoalTimer(
      goalId: json['goalId']! as String,
      date: LocalDate.parse(json['date']! as String),
      duration: Duration(milliseconds: json['duration']! as int),
      accumulated: Duration(milliseconds: json['accumulated']! as int),
      runningSince: since == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(since),
    );
  }

  @override
  Future<void> save(GoalTimer timer) => _database.writeState(
    StateKey.timer,
    jsonEncode({
      'goalId': timer.goalId,
      'date': '${timer.date}',
      'duration': timer.duration.inMilliseconds,
      'accumulated': timer.accumulated.inMilliseconds,
      'runningSince': timer.runningSince?.millisecondsSinceEpoch,
    }),
  );

  @override
  Future<void> clear() => _database.deleteState(StateKey.timer);

  @override
  Future<bool> delayExplained() async =>
      await _database.readState(StateKey.timerExplained) != null;

  @override
  Future<void> saveDelayExplained() =>
      _database.writeState(StateKey.timerExplained, 'true');

  @override
  Future<FocusSound> sound() async =>
      FocusSound.values.asNameMap()[await _database.readState(
        StateKey.timerSound,
      )] ??
      FocusSound.silence;

  @override
  Future<void> saveSound(FocusSound sound) =>
      _database.writeState(StateKey.timerSound, sound.name);
}

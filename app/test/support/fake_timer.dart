import 'package:mismetas/features/timer/domain/goal_timer.dart';
import 'package:mismetas/features/timer/domain/timer_alarm.dart';
import 'package:mismetas/features/timer/domain/timer_repository.dart';

class FakeTimerRepository implements TimerRepository {
  GoalTimer? saved;

  @override
  Future<GoalTimer?> current() async => saved;

  @override
  Future<void> save(GoalTimer timer) async => saved = timer;

  @override
  Future<void> clear() async => saved = null;
}

class FakeTimerAlarm implements TimerAlarm {
  /// Cuándo avisará Android, o nulo.
  DateTime? scheduled;
  final rung = <String>[];

  @override
  Future<void> schedule(GoalTimer timer, String goal) async =>
      scheduled = timer.endsAt;

  @override
  Future<void> cancel() async => scheduled = null;

  @override
  Future<void> ring(String goal) async => rung.add(goal);
}

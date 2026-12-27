import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/timer/domain/goal_timer.dart';
import 'package:mismetas/features/timer/domain/timer_alarm.dart';
import 'package:mismetas/features/timer/domain/timer_repository.dart';

class TimerUseCases {
  const TimerUseCases(this._repository, this._goals, this._alarm, this._now);

  final TimerRepository _repository;
  final GoalUseCases _goals;
  final TimerAlarm _alarm;
  final DateTime Function() _now;

  /// Con más retraso, la persona abrió la app después: Android ya avisó.
  static const _justFinished = Duration(seconds: 5);

  DateTime get now => _now();

  /// Lo que quedó en marcha al cerrar la app. Se descarta si ya no está la
  /// meta.
  Future<(GoalTimer, TrackedGoal)?> current() async {
    final timer = await _repository.current();
    if (timer == null) return null;
    final goals = await _goals.watchGoals().first;
    final goal = goals.where((g) => g.goal.id == timer.goalId).firstOrNull;
    if (goal != null) return (timer, goal);
    await discard();
    return null;
  }

  /// Nulo si la meta no tiene duración o ya hay otro en marcha (RF-21.8).
  Future<GoalTimer?> start(TrackedGoal goal) async {
    final measure = goal.goal.details.measure;
    if (measure is! Minutes || await _repository.current() != null) {
      return null;
    }
    final now = _now();
    return _run(
      GoalTimer(
        goalId: goal.goal.id,
        date: _goals.today,
        duration: Duration(minutes: measure.minutes),
        runningSince: now,
      ),
    );
  }

  /// Pide lo que haga falta para avisar del final. Verdadero si hay que
  /// explicar que el aviso puede llegar tarde (S-80).
  Future<bool> prepareAlarm(GoalTimer timer) async {
    await _alarm.askToNotify();
    // Lo mostrado antes de dar el permiso no se vio.
    await _alarm.schedule(timer);
    return !await _alarm.isPunctual() && !await _repository.delayExplained();
  }

  Future<void> answerDelay(GoalTimer timer, {required bool allow}) async {
    await _repository.saveDelayExplained();
    if (!allow) return;
    await _alarm.askToBePunctual();
    if (!timer.isPaused) await _alarm.schedule(timer);
  }

  Stream<void> get opened => _alarm.opened;

  Future<GoalTimer> pause(GoalTimer timer) async {
    final paused = timer.paused(_now());
    await _repository.save(paused);
    await _alarm.cancel();
    return paused;
  }

  Future<GoalTimer> resume(GoalTimer timer) => _run(timer.resumed(_now()));

  Future<GoalTimer> _run(GoalTimer timer) async {
    await _repository.save(timer);
    await _alarm.schedule(timer);
    return timer;
  }

  /// Marca la meta en el día en que se inició (RF-21.4, S-70). Falso si no se
  /// pudo guardar: el temporizador se conserva para intentarlo otra vez.
  Future<bool> complete(GoalTimer timer) async {
    final end = timer.endsAt;
    final onTime = end != null && _now().difference(end) < _justFinished;
    if (!await count(timer, CheckInStatus.done, keepAlarm: onTime)) {
      return false;
    }
    if (onTime) await _alarm.ring();
    return true;
  }

  /// Guarda cómo contó el día y termina (RF-21.5).
  Future<bool> count(
    GoalTimer timer,
    CheckInStatus status, {
    bool keepAlarm = false,
  }) async {
    final saved = await _goals.mark(timer.goalId, timer.date, status);
    // Si la meta ya no está o el día es muy antiguo, no hay nada que esperar.
    if (saved case Err(failure: GoalFailure.storage)) return false;
    await _repository.clear();
    if (!keepAlarm) await _alarm.cancel();
    return true;
  }

  /// Termina sin contar nada.
  Future<void> discard() async {
    await _repository.clear();
    await _alarm.cancel();
  }

  /// Devuelve el día a como estaba.
  Future<void> undo(GoalTimer timer, CheckInStatus before) async {
    await _goals.mark(timer.goalId, timer.date, before);
    await _alarm.cancel();
  }

  /// Al cerrar sesión, los datos ya se borraron.
  Future<void> silence() => _alarm.cancel();
}

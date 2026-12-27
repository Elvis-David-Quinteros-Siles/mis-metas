import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/timer/domain/goal_timer.dart';
import 'package:mismetas/features/timer/domain/timer_use_cases.dart';

sealed class TimerEvent {
  const TimerEvent();
}

/// Hay una sesión: se recupera lo que quedó en marcha.
final class TimerRestored extends TimerEvent {
  const TimerRestored();
}

final class TimerStarted extends TimerEvent {
  const TimerStarted(this.goal);
  final TrackedGoal goal;
}

final class TimerPaused extends TimerEvent {
  const TimerPaused();
}

final class TimerResumed extends TimerEvent {
  const TimerResumed();
}

/// Terminar antes: se pausa y se pregunta cómo contarlo (RF-21.5).
final class TimerEndRequested extends TimerEvent {
  const TimerEndRequested();
}

/// Nulo: no se cuenta.
final class TimerCounted extends TimerEvent {
  const TimerCounted(this.status);
  final CheckInStatus? status;
}

final class TimerUndone extends TimerEvent {
  const TimerUndone();
}

/// La persona ya vio el final.
final class TimerDismissed extends TimerEvent {
  const TimerDismissed();
}

final class TimerSignedOut extends TimerEvent {
  const TimerSignedOut();
}

/// La persona leyó que el aviso puede llegar tarde (S-80).
final class TimerDelayAnswered extends TimerEvent {
  const TimerDelayAnswered({required this.allow});
  final bool allow;
}

final class TimerTicked extends TimerEvent {
  const TimerTicked();
}

sealed class TimerState extends Equatable {
  const TimerState();

  @override
  List<Object?> get props => [];
}

final class TimerIdle extends TimerState {
  const TimerIdle();
}

final class TimerActive extends TimerState {
  const TimerActive(
    this.timer,
    this.goal, {
    required this.remaining,
    this.asking = false,
    this.explainDelay = false,
  });

  final GoalTimer timer;
  final TrackedGoal goal;
  final Duration remaining;

  /// Falta decir cómo contarlo.
  final bool asking;

  /// Falta explicar que el aviso final puede llegar tarde (S-80).
  final bool explainDelay;

  @override
  List<Object?> get props => [timer, goal, remaining, asking, explainDelay];
}

/// Terminó y la meta quedó marcada (RF-21.4).
final class TimerCompleted extends TimerState {
  const TimerCompleted(this.timer, this.goal);

  final GoalTimer timer;
  final TrackedGoal goal;

  @override
  List<Object?> get props => [timer, goal];
}

class TimerBloc extends Bloc<TimerEvent, TimerState> {
  TimerBloc(this._timers) : super(const TimerIdle()) {
    // Uno por uno: terminar y pausar a la vez no puede dejar los dos.
    on<TimerEvent>(
      _handle,
      transformer: (events, mapper) => events.asyncExpand(mapper),
    );
  }

  final TimerUseCases _timers;
  Timer? _ticker;

  /// La persona tocó un aviso del temporizador.
  Stream<void> get opened => _timers.opened;

  Future<void> _handle(TimerEvent event, Emitter<TimerState> emit) async {
    final current = state;
    switch (event) {
      case TimerRestored():
        if (current is! TimerIdle) return;
        if (await _timers.current() case (final timer, final goal)) {
          await _show(emit, timer, goal);
        }
      case TimerStarted(:final goal):
        if (current is TimerActive) return;
        if (await _timers.start(goal) case final timer?) {
          await _show(emit, timer, goal);
          if (await _timers.prepareAlarm(timer)) {
            await _show(emit, timer, goal, explainDelay: true);
          }
        } else if (await _timers.current() case (final timer, final goal)) {
          await _show(emit, timer, goal);
        }
      case TimerPaused():
        if (current is! TimerActive || current.timer.isPaused) return;
        if (current.timer.isOver(_timers.now)) {
          return _show(emit, current.timer, current.goal);
        }
        await _show(emit, await _timers.pause(current.timer), current.goal);
      case TimerResumed():
        if (current is! TimerActive || !current.timer.isPaused) return;
        await _show(emit, await _timers.resume(current.timer), current.goal);
      case TimerEndRequested():
        if (current is! TimerActive) return;
        if (current.timer.isOver(_timers.now)) {
          return _show(emit, current.timer, current.goal);
        }
        final paused = current.timer.isPaused
            ? current.timer
            : await _timers.pause(current.timer);
        await _show(emit, paused, current.goal, asking: true);
      case TimerCounted(:final status):
        if (current is! TimerActive) return;
        if (status == null) {
          await _timers.discard();
        } else if (!await _timers.count(current.timer, status)) {
          return;
        }
        _stopTicking();
        emit(const TimerIdle());
      case TimerTicked():
        if (current is! TimerActive || current.timer.isPaused) return;
        await _show(emit, current.timer, current.goal);
      case TimerDelayAnswered(:final allow):
        if (current is! TimerActive) return;
        await _timers.answerDelay(current.timer, allow: allow);
        await _show(emit, current.timer, current.goal, explainDelay: false);
      case TimerUndone():
        if (current is! TimerCompleted) return;
        await _timers.undo(
          current.timer,
          current.goal.statusOn(current.timer.date),
        );
        emit(const TimerIdle());
      case TimerDismissed():
        if (current is TimerCompleted) emit(const TimerIdle());
      case TimerSignedOut():
        _stopTicking();
        await _timers.silence();
        emit(const TimerIdle());
    }
  }

  Future<void> _show(
    Emitter<TimerState> emit,
    GoalTimer timer,
    TrackedGoal goal, {
    bool asking = false,
    bool? explainDelay,
  }) async {
    final before = state;
    final now = _timers.now;
    if (!timer.isPaused && timer.isOver(now)) {
      _stopTicking();
      if (await _timers.complete(timer)) {
        return emit(TimerCompleted(timer, goal));
      }
      // No se pudo guardar: se intenta otra vez al volver a la app.
    } else if (timer.isPaused) {
      _stopTicking();
    } else {
      _ticker ??= Timer.periodic(
        const Duration(seconds: 1),
        (_) => add(const TimerTicked()),
      );
    }
    emit(
      TimerActive(
        timer,
        goal,
        remaining: timer.remaining(now),
        asking: asking,
        explainDelay:
            explainDelay ?? (before is TimerActive && before.explainDelay),
      ),
    );
  }

  void _stopTicking() {
    _ticker?.cancel();
    _ticker = null;
  }

  @override
  Future<void> close() {
    _stopTicking();
    return super.close();
  }
}

import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/today/domain/day_plan.dart';
import 'package:mismetas/features/today/domain/welcome_back.dart';

sealed class TodayEvent {
  const TodayEvent();
}

final class TodayStarted extends TodayEvent {
  const TodayStarted();
}

/// La app volvió a primer plano.
final class TodayResumed extends TodayEvent {
  const TodayResumed();
}

/// Llegó la medianoche con la app en marcha.
final class _DayEnded extends TodayEvent {
  const _DayEnded();
}

final class DaySelected extends TodayEvent {
  const DaySelected(this.date);
  final LocalDate date;
}

final class GoalToggled extends TodayEvent {
  const GoalToggled(this.goalId);
  final String goalId;
}

final class MinimalRecorded extends TodayEvent {
  const MinimalRecorded(this.goalId);
  final String goalId;
}

/// Suma o resta en el día elegido (RF-20.2, RF-20.3).
final class AmountAdded extends TodayEvent {
  const AmountAdded(this.goalId, this.delta);
  final String goalId;
  final int delta;
}

/// La persona escribió el número (RF-20.3).
final class AmountSet extends TodayEvent {
  const AmountSet(this.goalId, this.total);
  final String goalId;
  final int total;
}

/// La persona acepta la propuesta de subir, o dice «Ahora no» (RF-29.2).
final class RaiseAnswered extends TodayEvent {
  const RaiseAnswered(this.goalId, {required this.accepted});
  final String goalId;
  final bool accepted;
}

/// Toma o quita el descanso de una fecha (RF-16.1).
final class RestChanged extends TodayEvent {
  const RestChanged(this.date, {required this.resting});
  final LocalDate date;
  final bool resting;
}

/// «Hoy no puedo» en el día elegido, y su «Deshacer» (RF-16.2).
final class SkipChanged extends TodayEvent {
  const SkipChanged(this.goalId, {required this.skipped});
  final String goalId;
  final bool skipped;
}

/// Por qué hoy no se puede, si la persona quiso contarlo (RF-32.4).
final class SkipReasonChosen extends TodayEvent {
  const SkipReasonChosen(this.goalId, this.why);
  final String goalId;
  final DayReason why;
}

/// «Ver todas», en el mensaje de regreso.
final class AllGoalsRequested extends TodayEvent {
  const AllGoalsRequested();
}

final class GoalDeleted extends TodayEvent {
  const GoalDeleted(this.goalId);
  final String goalId;
}

/// «Deshacer» después de borrar.
final class GoalRestored extends TodayEvent {
  const GoalRestored(this.goalId);
  final String goalId;
}

final class _GoalsChanged extends TodayEvent {
  const _GoalsChanged(this.goals);
  final List<TrackedGoal> goals;
}

final class _GoalsFailed extends TodayEvent {
  const _GoalsFailed();
}

/// Lo que quedó tras responder a la propuesta de subir. [isFinal], si llegó al
/// valor final.
typedef RaiseResult = ({
  String goalId,
  GoalMeasure measure,
  bool accepted,
  bool isFinal,
});

sealed class TodayState extends Equatable {
  const TodayState();

  @override
  List<Object?> get props => [];
}

final class TodayLoading extends TodayState {
  const TodayLoading();
}

/// Todavía no hay ninguna meta.
final class TodayEmpty extends TodayState {
  const TodayEmpty();
}

final class TodayError extends TodayState {
  const TodayError();
}

final class TodayReady extends TodayState {
  const TodayReady({
    required this.today,
    required this.plan,
    required this.week,
    this.order = const [],
    this.restsTomorrow = false,
    this.suggestion,
    this.failure,
    this.raised,
  });

  final LocalDate today;

  /// El día elegido, que puede ser hoy.
  final DayPlan plan;
  final List<DayPlan> week;

  /// Los id de todas las metas, de la más antigua a la más nueva. El lugar
  /// decide su color (S-48).
  final List<String> order;

  final bool restsTomorrow;

  /// La única meta que se muestra al volver después de faltar (RF-11.1).
  final TrackedGoal? suggestion;

  /// Un cambio que no se pudo guardar. Dura un solo estado.
  final GoalFailure? failure;

  /// También dura un solo estado.
  final RaiseResult? raised;

  bool get isToday => plan.date == today;

  /// La meta que se ve en el día elegido, o nulo si ya no está.
  TrackedGoal? goalOf(String id) =>
      plan.goals.where((g) => g.goal.id == id).firstOrNull;

  @override
  List<Object?> get props => [
    today,
    plan,
    week,
    order,
    restsTomorrow,
    suggestion,
    failure,
    raised,
  ];
}

class TodayBloc extends Bloc<TodayEvent, TodayState> {
  TodayBloc(this._goals, this._welcomeBack, this._now)
    : super(const TodayLoading()) {
    on<TodayStarted>((event, emit) async {
      _checkDay();
      await _registerOpening();
      await _changes?.cancel();
      _changes = _goals.watchGoals().listen(
        (goals) => add(_GoalsChanged(goals)),
        onError: (Object _) => add(const _GoalsFailed()),
      );
    });
    on<TodayResumed>((event, emit) async {
      _checkDay();
      await _registerOpening();
      _show(emit);
    });
    on<_DayEnded>((event, emit) {
      if (_checkDay()) _show(emit);
    });
    on<DaySelected>((event, emit) {
      final oldest = _today.addDays(-GoalUseCases.correctableDays);
      if (event.date > _today || event.date < oldest) return;
      _selected = event.date;
      _returning = false;
      _show(emit);
    });
    on<GoalToggled>((event, emit) {
      _returning = false;
      return _write(emit, _goals.toggle(event.goalId, _selected));
    });
    on<MinimalRecorded>((event, emit) {
      _returning = false;
      return _write(emit, _goals.recordMinimal(event.goalId, _selected));
    });
    on<AmountAdded>((event, emit) {
      _returning = false;
      return _write(
        emit,
        _goals.addAmount(event.goalId, _selected, event.delta),
      );
    });
    on<AmountSet>(
      (event, emit) =>
          _write(emit, _goals.setAmount(event.goalId, _selected, event.total)),
    );
    on<RestChanged>(
      (event, emit) =>
          _write(emit, _goals.setRest(event.date, resting: event.resting)),
    );
    on<SkipChanged>(
      (event, emit) => _write(
        emit,
        _goals.setSkipped(event.goalId, _selected, skipped: event.skipped),
      ),
    );
    on<SkipReasonChosen>(
      (event, emit) => _write(
        emit,
        _goals.setSkipReason(
          event.goalId,
          _today,
          event.why.reason,
          text: event.why.text,
        ),
      ),
    );
    on<RaiseAnswered>(
      (event, emit) =>
          _answerRaise(emit, event.goalId, accepted: event.accepted),
    );
    on<AllGoalsRequested>((event, emit) {
      _returning = false;
      _show(emit);
    });
    on<GoalDeleted>((event, emit) => _write(emit, _goals.delete(event.goalId)));
    on<GoalRestored>(
      (event, emit) => _write(emit, _goals.restore(event.goalId)),
    );
    on<_GoalsChanged>((event, emit) {
      _latest = event.goals;
      _show(emit);
    });
    on<_GoalsFailed>((event, emit) => emit(const TodayError()));
  }

  final GoalUseCases _goals;
  final WelcomeBack _welcomeBack;
  final DateTime Function() _now;
  StreamSubscription<List<TrackedGoal>>? _changes;
  Timer? _midnight;
  List<TrackedGoal>? _latest;
  late LocalDate _today;
  late LocalDate _selected;
  bool _started = false;
  bool _returning = false;

  Future<void> _registerOpening() async {
    try {
      if (await _welcomeBack.registerOpening(_today)) _returning = true;
    } on Exception catch (e, trace) {
      addError(e, trace); // Sin el mensaje de regreso, la pantalla sirve igual.
    }
  }

  /// Pasa al día nuevo si cambió, y espera a la próxima medianoche (RF-04.6).
  bool _checkDay() {
    final now = _now();
    final today = LocalDate.of(now);
    final changed = !_started || today != _today;
    if (changed) {
      _started = true;
      _today = today;
      _selected = today;
    }
    _midnight?.cancel();
    _midnight = Timer(
      today.addDays(1).midnight.difference(now),
      () => add(const _DayEnded()),
    );
    return changed;
  }

  void _show(
    Emitter<TodayState> emit, {
    GoalFailure? failure,
    RaiseResult? raised,
  }) {
    final goals = _latest;
    if (goals == null) return;
    emit(
      goals.isEmpty
          ? const TodayEmpty()
          : TodayReady(
              today: _today,
              plan: DayPlan.of(goals, _selected, today: _today),
              week: weekOf(goals, _today),
              order: [for (final g in goals) g.goal.id],
              restsTomorrow: goals.any(
                (g) => g.restDays.contains(_today.addDays(1)),
              ),
              suggestion: _returning
                  ? WelcomeBack.suggestion(goals, _today)
                  : null,
              failure: failure,
              raised: raised,
            ),
    );
  }

  Future<void> _answerRaise(
    Emitter<TodayState> emit,
    String id, {
    required bool accepted,
  }) async {
    final goal = _latest?.where((g) => g.goal.id == id).firstOrNull;
    final next = goal?.raiseOffer(_today);
    if (goal == null || next == null) return;
    final measure = goal.goal.details.measure!;
    final result = accepted
        ? await _goals.raise(id)
        : switch (await _goals.postponeRaise(id)) {
            Ok() => const Ok<bool, GoalFailure>(false),
            Err(:final failure) => Err<bool, GoalFailure>(failure),
          };
    switch (result) {
      case Ok(value: final isFinal):
        _show(
          emit,
          raised: (
            goalId: id,
            measure: accepted ? measure.withValue(next) : measure,
            accepted: accepted,
            isFinal: isFinal,
          ),
        );
      case Err(:final failure):
        _show(emit, failure: failure);
    }
    _show(emit);
  }

  Future<void> _write(
    Emitter<TodayState> emit,
    Future<Result<void, GoalFailure>> change,
  ) async {
    if (await change case Err(:final failure)) {
      _show(emit, failure: failure);
      _show(emit);
    }
  }

  @override
  Future<void> close() async {
    _midnight?.cancel();
    await _changes?.cancel();
    return super.close();
  }
}

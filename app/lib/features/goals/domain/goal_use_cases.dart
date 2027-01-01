import 'package:equatable/equatable.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';
import 'package:mismetas/features/goals/domain/goals_repository.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';

/// Lo que hay en el formulario, todavía sin revisar.
final class GoalDraft extends Equatable {
  const GoalDraft({
    required this.text,
    this.days = everyDay,
    this.weeklyTimes,
    this.dayPart = DayPart.anytime,
    this.cue = '',
    this.why = '',
    this.minimalVersion = '',
    this.photoId,
    this.measure,
    this.important = false,
    this.areaId,
    this.quitting = false,
    this.ramp,
  });

  factory GoalDraft.of(Goal goal) {
    final details = goal.details;
    return GoalDraft(
      text: details.text,
      days: goal.plannedRhythm.days,
      weeklyTimes: goal.plannedRhythm.weeklyTimes,
      dayPart: details.dayPart,
      cue: details.cue ?? '',
      why: details.why ?? '',
      minimalVersion: details.minimalVersion ?? '',
      photoId: details.photoId,
      measure: details.measure,
      important: details.important,
      areaId: details.areaId,
      quitting: details.quitting,
      ramp: details.ramp?.plan,
    );
  }

  final String text;
  final Set<int> days;

  /// Si no es nulo, [days] no cuenta (RF-27.1).
  final int? weeklyTimes;
  final DayPart dayPart;
  final String cue;
  final String why;
  final String minimalVersion;
  final String? photoId;
  final GoalMeasure? measure;
  final bool important;
  final String? areaId;

  /// Sin cantidad, duración ni versión mínima: lo escrito en ellas no cuenta
  /// (RF-28.4).
  final bool quitting;

  /// Solo cuenta si hay cantidad o duración (RF-29.1).
  final RampPlan? ramp;

  GoalFailure? get failure {
    if (text.trim().isEmpty) return GoalFailure.textRequired;
    if (_length(text) > shortText) return GoalFailure.textTooLong;
    if (weeklyTimes case final times? when times < 1 || times > maxWeekly) {
      return GoalFailure.weeklyTimesNotAllowed;
    }
    if (rhythm.days.isEmpty) return GoalFailure.noDays;
    if (_length(cue) > shortText) return GoalFailure.cueTooLong;
    if (_length(why) > longText) return GoalFailure.whyTooLong;
    if (_length(minimalVersion) > shortText) {
      return GoalFailure.minimalVersionTooLong;
    }
    final isRampWrong = switch ((details.measure, ramp)) {
      (final measure?, (:final to, :final by)) =>
        by < 1 || to <= measure.value || to > mostOf(measure),
      _ => false,
    };
    if (isRampWrong) return GoalFailure.rampNotAllowed;
    return switch (measure) {
      Quantity(:final target) when target < 2 || target > DayRecord.maxAmount =>
        GoalFailure.targetNotAllowed,
      Quantity(:final unit) when _length(unit ?? '') > unitText =>
        GoalFailure.unitTooLong,
      Minutes(:final minutes) when minutes < 1 || minutes > maxMinutes =>
        GoalFailure.minutesNotAllowed,
      _ => null,
    };
  }

  Rhythm get rhythm => switch (weeklyTimes) {
    null => Rhythm(days),
    final times => Rhythm.weekly(times),
  };

  GoalDetails get details => GoalDetails(
    text: text.trim(),
    dayPart: dayPart,
    cue: _optional(cue),
    why: _optional(why),
    minimalVersion: quitting ? null : _optional(minimalVersion),
    photoId: photoId,
    measure: switch (measure) {
      _ when quitting => null,
      Quantity(:final target, :final unit) => Quantity(
        target,
        _optional(unit ?? ''),
      ),
      final other => other,
    },
    important: important,
    areaId: areaId,
    quitting: quitting,
  );

  static int mostOf(GoalMeasure measure) => switch (measure) {
    Quantity() => DayRecord.maxAmount,
    Minutes() => maxMinutes,
  };

  /// Con la subida. Los 7 días se cuentan desde [since] si cambió ella o la
  /// medida (RF-29.2).
  GoalDetails detailsOn(LocalDate since, {GoalDetails? before}) {
    final plan = ramp;
    if (plan == null || details.measure == null) return details;
    final isSame =
        before?.ramp?.plan == plan && before?.measure == details.measure;
    return details.withRamp(
      isSame ? before!.ramp : Ramp(to: plan.to, by: plan.by, since: since),
    );
  }

  /// Si hay algo escrito en «Más detalles».
  bool get hasExtras =>
      dayPart != DayPart.anytime ||
      cue.isNotEmpty ||
      why.isNotEmpty ||
      minimalVersion.isNotEmpty ||
      photoId != null ||
      measure != null ||
      important;

  GoalDraft copyWith({
    String? text,
    Set<int>? days,
    int? Function()? weeklyTimes,
    DayPart? dayPart,
    String? cue,
    String? why,
    String? minimalVersion,
    String? Function()? photoId,
    GoalMeasure? Function()? measure,
    bool? important,
    String? Function()? areaId,
    bool? quitting,
    RampPlan? Function()? ramp,
  }) => GoalDraft(
    text: text ?? this.text,
    days: days ?? this.days,
    weeklyTimes: weeklyTimes == null ? this.weeklyTimes : weeklyTimes(),
    dayPart: dayPart ?? this.dayPart,
    cue: cue ?? this.cue,
    why: why ?? this.why,
    minimalVersion: minimalVersion ?? this.minimalVersion,
    photoId: photoId == null ? this.photoId : photoId(),
    measure: measure == null ? this.measure : measure(),
    important: important ?? this.important,
    areaId: areaId == null ? this.areaId : areaId(),
    quitting: quitting ?? this.quitting,
    ramp: ramp == null ? this.ramp : ramp(),
  );

  @override
  List<Object?> get props => [
    text,
    days,
    weeklyTimes,
    dayPart,
    cue,
    why,
    minimalVersion,
    photoId,
    measure,
    important,
    areaId,
    quitting,
    ramp,
  ];

  @override
  bool get stringify => false;

  static const shortText = 120;
  static const longText = 300;
  static const unitText = 20;
  static const maxMinutes = 180;
  static const maxWeekly = 6;

  // El servidor cuenta igual: un emoji simple es un carácter.
  static int _length(String value) => value.trim().runes.length;

  static String? _optional(String value) =>
      value.trim().isEmpty ? null : value.trim();
}

class GoalUseCases {
  const GoalUseCases(this._repository, this._newId, this._now);

  /// Días anteriores a hoy que se pueden corregir (RF-04.5).
  static const correctableDays = 6;

  /// Desde esta cantidad en un día se sugiere empezar con menos (RF-03.4).
  static const manyGoals = 6;
  static const fewestManyGoals = 3;
  static const mostManyGoals = 12;

  /// Metas importantes a la vez (RF-22.1).
  static const maxImportant = 3;

  final GoalsRepository _repository;
  final String Function() _newId;
  final DateTime Function() _now;

  LocalDate get today => LocalDate.of(_now());

  Stream<List<TrackedGoal>> watchGoals() => _repository.watchGoals();

  /// Metas que todavía se pueden recuperar (RF-08.2).
  Stream<List<Goal>> watchDeleted() => _repository.watchDeleted().map(
    (goals) => goals.where((g) => !g.isExpired(_now())).toList(),
  );

  int daysLeft(Goal deleted) {
    final left = deleted.deletedAt!.add(Goal.trashTime).difference(_now());
    return (left.inMinutes / Duration.minutesPerDay).ceil();
  }

  /// Si con una meta más en [days], algún día llega a [limit].
  bool isCrowded(
    Set<int> days,
    List<TrackedGoal> others, {
    int limit = manyGoals,
  }) => days.any(
    (day) =>
        others.where((g) => g.goal.daysOn(today).contains(day)).length + 1 >=
        limit,
  );

  /// Si se puede señalar una más. Otro teléfono puede haber dejado más de
  /// [maxImportant] (S-78).
  static bool canBeImportant(Iterable<TrackedGoal> others) =>
      others.where((g) => g.goal.details.important).length < maxImportant;

  Future<Result<Goal, GoalFailure>> create(GoalDraft draft) async {
    if (draft.failure case final failure?) return Err(failure);
    final goal = Goal(
      id: _newId(),
      details: draft.detailsOn(today),
      schedules: [Schedule.of(today, draft.rhythm)],
      createdOn: today,
    );
    return switch (await _repository.create(goal)) {
      Ok() => Ok(goal),
      Err(:final failure) => Err(failure),
    };
  }

  Future<Result<void, GoalFailure>> edit(String id, GoalDraft draft) async {
    if (draft.failure case final failure?) return Err(failure);
    return _repository.update(id, GoalOperation.update, (current) {
      final goal = current.goal.withDetails(
        draft.detailsOn(
          current.nextCountFrom(today),
          before: current.goal.details,
        ),
      );
      final rhythm = draft.rhythm;
      if (rhythm == goal.plannedRhythm) return goal;
      return goal.reschedule(rhythm, goal.startOf(rhythm, today), today: today);
    });
  }

  /// Acepta la propuesta de subir (RF-29.2). Verdadero si llegó al valor final
  /// (RF-29.5). Si ya no hay propuesta, no cambia nada.
  Future<Result<bool, GoalFailure>> raise(String id) async {
    var isFinal = false;
    final result = await _changeDetails(id, (current) {
      final value = current.raiseOffer(today);
      if (value == null) return null;
      final raised = current.goal.details.withValue(
        value,
        since: current.nextCountFrom(today),
      );
      isFinal = raised.ramp == null;
      return raised;
    });
    return switch (result) {
      Ok() => Ok(isFinal),
      Err(:final failure) => Err(failure),
    };
  }

  /// «Ahora no»: la propuesta vuelve después de otros 7 días (RF-29.3).
  Future<Result<void, GoalFailure>> postponeRaise(String id) =>
      _changeDetails(id, (current) {
        final details = current.goal.details;
        return switch (details.ramp) {
          null => null,
          final ramp => details.withRamp(
            Ramp(to: ramp.to, by: ramp.by, since: current.nextCountFrom(today)),
          ),
        };
      });

  /// Baja un aumento, sin tocar los días anteriores (RF-29.4).
  Future<Result<void, GoalFailure>> lower(String id) =>
      _changeDetails(id, (current) {
        final details = current.goal.details;
        return switch (details.previousValue) {
          null => null,
          final value => details.withValue(
            value,
            since: current.nextCountFrom(today),
          ),
        };
      });

  Future<Result<void, GoalFailure>> _changeDetails(
    String id,
    GoalDetails? Function(TrackedGoal current) change,
  ) => _repository.update(id, GoalOperation.update, (current) {
    final details = change(current);
    return details == null ? current.goal : current.goal.withDetails(details);
  });

  /// Desde hoy, o desde mañana si hoy ya se cumplió (S-123), hasta [until]
  /// incluido.
  Future<Result<void, GoalFailure>> pause(String id, {LocalDate? until}) async {
    if (until != null && until <= today) {
      return const Err(GoalFailure.dateNotAllowed);
    }
    return _repository.update(id, GoalOperation.update, (current) {
      final from = current.isFulfilledOn(today) ? today.addDays(1) : today;
      return current.goal.paused(GoalPause(from, until));
    });
  }

  /// Las que ya estaban en pausa siguen como estaban (RF-26.2).
  Future<Result<void, GoalFailure>> pauseAll({LocalDate? until}) async {
    for (final tracked in await _repository.watchGoals().first) {
      if (tracked.goal.pauseAt(today) != null) continue;
      final result = await pause(tracked.goal.id, until: until);
      if (result is Err<void, GoalFailure>) return result;
    }
    return const Ok(null);
  }

  Future<Result<void, GoalFailure>> resumeAll() async {
    for (final tracked in await _repository.watchGoals().first) {
      if (tracked.goal.pauseAt(today) == null) continue;
      final result = await resume(tracked.goal.id);
      if (result is Err<void, GoalFailure>) return result;
    }
    return const Ok(null);
  }

  Future<Result<void, GoalFailure>> resume(String id) => _repository.update(
    id,
    GoalOperation.update,
    (current) => current.goal.resumed(today),
  );

  Future<Result<void, GoalFailure>> delete(String id) => _repository.update(
    id,
    GoalOperation.delete,
    (current) => current.goal.deleted(_now()),
  );

  /// Sirve para «Deshacer» y para «Borradas».
  Future<Result<void, GoalFailure>> restore(String id) =>
      _repository.update(id, GoalOperation.restore, (current) {
        final deletedAt = current.goal.deletedAt;
        if (deletedAt == null) return current.goal;
        final deletedOn = LocalDate.of(deletedAt);
        return current.goal.restored(
          deletedOn: deletedOn,
          fulfilledThatDay: current.isFulfilledOn(deletedOn),
          today: today,
        );
      });

  /// Un toque marca o desmarca (RF-04.2).
  Future<Result<void, GoalFailure>> toggle(String id, LocalDate date) =>
      _record(
        id,
        date,
        (current) => _marked(
          current,
          date,
          current.isFulfilledOn(date) ? CheckInStatus.none : CheckInStatus.done,
        ),
      );

  /// Deja el día en [status], esté como esté.
  Future<Result<void, GoalFailure>> mark(
    String id,
    LocalDate date,
    CheckInStatus status,
  ) => _record(id, date, (current) => _marked(current, date, status));

  /// Suma [delta], que puede ser negativo (RF-20.2, RF-20.3).
  Future<Result<void, GoalFailure>> addAmount(
    String id,
    LocalDate date,
    int delta,
  ) => _add(id, date, (_) => delta);

  /// Deja el día en [total] (RF-20.3).
  Future<Result<void, GoalFailure>> setAmount(
    String id,
    LocalDate date,
    int total,
  ) => _add(id, date, (current) => total - current.amountOn(date));

  Future<Result<void, GoalFailure>> _add(
    String id,
    LocalDate date,
    int Function(TrackedGoal current) deltaOf,
  ) async {
    if (!_canRecord(date)) return const Err(GoalFailure.dateNotAllowed);
    return _repository.addAmount(id, date, (current) {
      final target = current.targetOn(date, today);
      if (target == null) return null;
      final before = current.recordOn(date) ?? const DayRecord();
      final hour = _hourOn(date);
      final record = before.add(deltaOf(current), target, hour: hour);
      final delta = record.amount - before.amount;
      return delta == 0 ? null : (delta: delta, hour: hour, record: record);
    });
  }

  /// No hace nada si la meta no tiene una versión mínima escrita (S-02).
  Future<Result<void, GoalFailure>> recordMinimal(String id, LocalDate date) =>
      _record(
        id,
        date,
        (current) => current.goal.details.minimalVersion == null
            ? null
            : _marked(current, date, CheckInStatus.minimal),
      );

  /// «Hoy no puedo» y su «Deshacer» (RF-16.2). Lo cumplido no se toca.
  Future<Result<void, GoalFailure>> setSkipped(
    String id,
    LocalDate date, {
    required bool skipped,
  }) => _record(
    id,
    date,
    (current) =>
        current.isFulfilledOn(date) || current.skipped.contains(date) == skipped
        ? null
        : _marked(current, date, CheckInStatus.none, skipped: skipped),
  );

  /// Un descanso para mañana, hoy o los días que se pueden corregir (RF-16.1).
  Future<Result<void, GoalFailure>> setRest(
    LocalDate date, {
    required bool resting,
  }) async => date > today.addDays(1) || _isTooOld(date)
      ? const Err(GoalFailure.dateNotAllowed)
      : _repository.setRest(date, resting: resting);

  /// El motivo de un «Hoy no puedo», que se puede elegir después (RF-32.4).
  Future<Result<void, GoalFailure>> setSkipReason(
    String id,
    LocalDate date,
    SkipReason reason, {
    String? text,
  }) async {
    final clean = text?.trim() ?? '';
    if (clean.length > DayRecord.maxReasonText) {
      return const Err(GoalFailure.reasonTooLong);
    }
    final hasText = reason == SkipReason.other && clean.isNotEmpty;
    return _record(
      id,
      date,
      (current) => current.skipped.contains(date)
          ? _marked(
              current,
              date,
              CheckInStatus.none,
              skipped: true,
              reason: (reason: reason, text: hasText ? clean : null),
            )
          : null,
    );
  }

  /// La racha cuenta desde hoy; el historial se conserva (RF-16.6).
  Future<Result<void, GoalFailure>> restart(String id) => _repository.update(
    id,
    GoalOperation.update,
    (current) => current.goal.restarted(today),
  );

  DayRecord _marked(
    TrackedGoal current,
    LocalDate date,
    CheckInStatus status, {
    bool skipped = false,
    DayReason? reason,
  }) => (current.recordOn(date) ?? const DayRecord()).mark(
    status,
    skipped: skipped,
    target: current.targetOn(date, today),
    reason: reason,
    hour: _hourOn(date),
  );

  /// Corregir otro día no dice a qué hora se cumplió (RF-33.2).
  int? _hourOn(LocalDate date) => date == today ? _now().hour : null;

  bool _canRecord(LocalDate date) => date <= today && !_isTooOld(date);

  bool _isTooOld(LocalDate date) => date < today.addDays(-correctableDays);

  Future<Result<void, GoalFailure>> _record(
    String id,
    LocalDate date,
    DayRecord? Function(TrackedGoal current) change,
  ) async {
    if (!_canRecord(date)) return const Err(GoalFailure.dateNotAllowed);
    return _repository.record(id, date, change);
  }
}

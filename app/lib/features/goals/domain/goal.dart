import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';

enum DayPart { morning, afternoon, night, anytime }

const everyDay = {1, 2, 3, 4, 5, 6, 7};

/// Días fijos, de 1 (lunes) a 7 (domingo), o de 1 a 6 veces por semana. Estas
/// llevan los siete días, para que la app 13 las entienda (RF-27.1, S-107).
final class Rhythm extends Equatable {
  const Rhythm(this.days) : weeklyTimes = null;

  const Rhythm.weekly(int this.weeklyTimes) : days = everyDay;

  final Set<int> days;
  final int? weeklyTimes;

  bool get isWeekly => weeklyTimes != null;

  @override
  List<Object?> get props => [days, weeklyTimes];
}

/// Días programados desde una fecha, de 1 (lunes) a 7 (domingo). Sin días, la
/// meta estaba en «Borradas» (RF-05.6) o en pausa (RF-26.3).
final class Schedule extends Equatable {
  const Schedule(this.effectiveFrom, this.days, [this.weeklyTimes]);

  Schedule.of(this.effectiveFrom, Rhythm rhythm)
    : days = rhythm.days,
      weeklyTimes = rhythm.weeklyTimes;

  /// Bit 0 = lunes … bit 6 = domingo, igual que en el servidor.
  factory Schedule.ofMask(
    LocalDate effectiveFrom,
    int mask, [
    int? weeklyTimes,
  ]) => Schedule(effectiveFrom, {
    for (final day in everyDay)
      if (mask & (1 << (day - 1)) != 0) day,
  }, weeklyTimes);

  final LocalDate effectiveFrom;
  final Set<int> days;
  final int? weeklyTimes;

  Rhythm get rhythm => switch (weeklyTimes) {
    null => Rhythm(days),
    final times => Rhythm.weekly(times),
  };

  int get daysMask => days.fold(0, (mask, day) => mask | (1 << (day - 1)));

  @override
  List<Object?> get props => [effectiveFrom, days, weeklyTimes];
}

/// Las fechas en que una meta no toca, las dos incluidas. [until] es nulo si no
/// tiene fecha final (RF-26.1).
final class GoalPause extends Equatable {
  const GoalPause(this.from, [this.until]);

  final LocalDate from;
  final LocalDate? until;

  @override
  List<Object?> get props => [from, until];
}

/// Cómo se cuenta una meta que no se marca de una vez. Nunca tiene cantidad y
/// duración juntas (S-67).
sealed class GoalMeasure extends Equatable {
  const GoalMeasure();

  /// La cantidad o los minutos.
  int get value;

  /// El menor valor que tiene sentido: con 1 no hay nada que contar.
  int get lowest;

  GoalMeasure withValue(int value);

  @override
  bool get stringify => false;
}

/// «8 vasos» (RF-20.1).
final class Quantity extends GoalMeasure {
  const Quantity(this.target, [this.unit]);

  final int target;
  final String? unit;

  @override
  int get value => target;

  @override
  int get lowest => 2;

  @override
  Quantity withValue(int value) => Quantity(value, unit);

  @override
  List<Object?> get props => [target, unit];
}

/// Minutos de temporizador (RF-21.1).
final class Minutes extends GoalMeasure {
  const Minutes(this.minutes);

  final int minutes;

  @override
  int get value => minutes;

  @override
  int get lowest => 1;

  @override
  Minutes withValue(int value) => Minutes(value);

  @override
  List<Object?> get props => [minutes];
}

/// Hasta dónde subir y de cuánto en cuánto: lo que elige la persona.
typedef RampPlan = ({int to, int by});

/// Subir poco a poco: «de 10 a 30 minutos, de 5 en 5» (RF-29.1).
final class Ramp extends Equatable {
  const Ramp({required this.to, required this.by, required this.since});

  final int to;
  final int by;

  /// Desde cuándo se cuentan los 7 días cumplidos.
  final LocalDate since;

  /// Cuántos días cumplidos con el valor actual hacen falta (RF-29.2).
  static const daysToRaise = 7;

  RampPlan get plan => (to: to, by: by);

  /// Queda algo por subir.
  bool fits(GoalMeasure? measure) => measure != null && to > measure.value;

  @override
  List<Object?> get props => [to, by, since];
}

/// Lo que la persona escribe de una meta.
final class GoalDetails extends Equatable {
  const GoalDetails({
    required this.text,
    this.dayPart = DayPart.anytime,
    this.cue,
    this.why,
    this.minimalVersion,
    this.photoId,
    this.measure,
    this.important = false,
    this.areaId,
    this.quitting = false,
    this.ramp,
  });

  final String text;
  final DayPart dayPart;
  final String? cue;
  final String? why;
  final String? minimalVersion;
  final String? photoId;
  final GoalMeasure? measure;

  /// Aparece primero dentro de su momento (RF-22.1).
  final bool important;

  /// Si esa área ya se quitó, equivale a no tener (RF-25.2).
  final String? areaId;

  /// Hábito para dejar: se marca cada día logrado (RF-28).
  final bool quitting;

  /// Nulo si no sube poco a poco.
  final Ramp? ramp;

  /// La cantidad por alcanzar en el día, si tiene.
  int? get target => switch (measure) {
    Quantity(:final target) => target,
    _ => null,
  };

  GoalDetails withPhoto(String? photoId) => _copy(photoId: () => photoId);

  GoalDetails withRamp(Ramp? ramp) => _copy(ramp: () => ramp);

  /// El valor siguiente, sin pasar del final. Nulo si no hay nada que subir.
  int? get nextValue => switch ((measure, ramp)) {
    (final measure?, final ramp?) when ramp.fits(measure) => min(
      measure.value + ramp.by,
      ramp.to,
    ),
    _ => null,
  };

  /// El valor anterior (RF-29.4). Nulo si no sube poco a poco o ya es el menor.
  int? get previousValue => switch ((measure, ramp)) {
    (final measure?, final ramp?) when measure.value > measure.lowest => max(
      measure.value - ramp.by,
      measure.lowest,
    ),
    _ => null,
  };

  /// Con [value], y los 7 días otra vez desde [since]. Al llegar al final ya no
  /// queda nada que subir (RF-29.5).
  GoalDetails withValue(int value, {required LocalDate since}) {
    final changed = measure!.withValue(value);
    final next = Ramp(to: ramp!.to, by: ramp!.by, since: since);
    return _copy(
      measure: () => changed,
      ramp: () => next.fits(changed) ? next : null,
    );
  }

  GoalDetails _copy({
    String? Function()? photoId,
    GoalMeasure? Function()? measure,
    Ramp? Function()? ramp,
  }) => GoalDetails(
    text: text,
    dayPart: dayPart,
    cue: cue,
    why: why,
    minimalVersion: minimalVersion,
    photoId: photoId == null ? this.photoId : photoId(),
    measure: measure == null ? this.measure : measure(),
    important: important,
    areaId: areaId,
    quitting: quitting,
    ramp: ramp == null ? this.ramp : ramp(),
  );

  @override
  List<Object?> get props => [
    text,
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
}

final class Goal extends Equatable {
  const Goal({
    required this.id,
    required this.details,
    required this.schedules,
    required this.createdOn,
    this.deletedAt,
    this.restartedOn,
    this.revision = 0,
  });

  static const trashTime = Duration(days: 30);

  /// Cuándo vuelve una meta en pausa sin fecha final. Igual que en el servidor.
  static final never = LocalDate(9999, 12, 31);

  final String id;
  final GoalDetails details;

  /// En orden de fecha. El primero empieza el día de la creación.
  final List<Schedule> schedules;
  final LocalDate createdOn;
  final DateTime? deletedAt;

  /// «Empezar de nuevo»: la racha cuenta desde aquí (RF-16.6).
  final LocalDate? restartedOn;

  /// Última revisión conocida del servidor; 0 si todavía no se envió.
  final int revision;

  Schedule? scheduleOn(LocalDate date) =>
      schedules.lastWhereOrNull((s) => s.effectiveFrom <= date);

  Set<int> daysOn(LocalDate date) => scheduleOn(date)?.days ?? const {};

  /// Nulo si ese día tenía días fijos o no estaba programada.
  int? weeklyTimesOn(LocalDate date) => scheduleOn(date)?.weeklyTimes;

  bool isScheduledOn(LocalDate date) => daysOn(date).contains(date.weekday);

  bool isExpired(DateTime now) =>
      deletedAt != null && !now.isBefore(deletedAt!.add(trashTime));

  Goal withDetails(GoalDetails details) => _copy(details: details);

  Goal restarted(LocalDate today) => _copy(restartedOn: today);

  /// El de esa fecha o, si está en pausa, el que tendrá al volver.
  Rhythm rhythmOn(LocalDate date) {
    final current = scheduleOn(date);
    if (current != null && current.days.isNotEmpty) return current.rhythm;
    return schedules
            .where((s) => s.effectiveFrom > date && s.days.isNotEmpty)
            .firstOrNull
            ?.rhythm ??
        const Rhythm({});
  }

  /// El último elegido, aunque empiece el lunes o al terminar la pausa.
  Rhythm get plannedRhythm =>
      schedules.lastWhereOrNull((s) => s.days.isNotEmpty)?.rhythm ??
      const Rhythm({});

  /// Desde cuándo valdría [rhythm]. Entre días fijos, hoy. Si cambia las veces
  /// por semana, el lunes siguiente, para no partir la semana (RF-27.7); salvo
  /// que se haya creado hoy o esté en pausa (S-126).
  LocalDate startOf(Rhythm rhythm, LocalDate today) {
    final current = rhythmOn(today);
    final isNow =
        rhythm == current ||
        !(rhythm.isWeekly || current.isWeekly) ||
        createdOn >= today ||
        daysOn(today).isEmpty;
    return isNow ? today : today.monday.addDays(7);
  }

  /// La pausa en curso o la que empieza después de [today].
  GoalPause? pauseAt(LocalDate today) {
    for (final (index, schedule) in schedules.indexed) {
      if (schedule.days.isNotEmpty) continue;
      final back = schedules.elementAtOrNull(index + 1)?.effectiveFrom ?? never;
      if (back <= today) continue;
      return GoalPause(
        schedule.effectiveFrom,
        back == never ? null : back.addDays(-1),
      );
    }
    return null;
  }

  /// Lo previsto después de [today] deja de valer: cambiar los días de una meta
  /// en pausa la reanuda (S-119).
  Goal reschedule(Rhythm rhythm, LocalDate from, {required LocalDate today}) {
    final kept = schedules.where((s) => s.effectiveFrom <= today);
    return _copy(
      schedules: [
        ...kept.where((s) => s.effectiveFrom < from),
        Schedule.of(from, rhythm),
        ...kept.where((s) => s.effectiveFrom > from),
      ],
    );
  }

  /// Detrás de la pausa queda un horario con el ritmo que tenía, para no
  /// perderlo. El servidor aplica la misma regla.
  Goal paused(GoalPause pause) => _copy(
    schedules: [
      ...schedules.where((s) => s.effectiveFrom < pause.from),
      Schedule(pause.from, const {}),
      Schedule.of(pause.until?.addDays(1) ?? never, plannedRhythm),
    ],
  );

  Goal resumed(LocalDate today) => pauseAt(today) == null
      ? this
      : reschedule(plannedRhythm, today, today: today);

  Goal deleted(DateTime at) =>
      deletedAt == null ? _copy(deletedAt: () => at) : this;

  /// Los días en «Borradas» quedan sin programar (RF-05.6, S-26). El servidor
  /// aplica la misma regla.
  Goal restored({
    required LocalDate deletedOn,
    required bool fulfilledThatDay,
    required LocalDate today,
  }) {
    if (deletedAt == null) return this;
    var pause = fulfilledThatDay ? deletedOn.addDays(1) : deletedOn;
    if (pause < createdOn) pause = createdOn;
    if (pause >= today) return _copy(deletedAt: () => null);
    return _copy(
      deletedAt: () => null,
      schedules: [
        ...schedules.where((s) => s.effectiveFrom < pause),
        Schedule(pause, const {}),
        if (scheduleOn(today) case final current?)
          Schedule(today, current.days, current.weeklyTimes),
        ...schedules.where((s) => s.effectiveFrom > today),
      ],
    );
  }

  Goal _copy({
    GoalDetails? details,
    List<Schedule>? schedules,
    DateTime? Function()? deletedAt,
    LocalDate? restartedOn,
  }) => Goal(
    id: id,
    details: details ?? this.details,
    schedules: schedules ?? this.schedules,
    createdOn: createdOn,
    deletedAt: deletedAt == null ? this.deletedAt : deletedAt(),
    restartedOn: restartedOn ?? this.restartedOn,
    revision: revision,
  );

  @override
  List<Object?> get props => [
    id,
    details,
    schedules,
    createdOn,
    deletedAt,
    restartedOn,
    revision,
  ];

  @override
  bool get stringify => false;
}

extension<T> on List<T> {
  T? lastWhereOrNull(bool Function(T) test) {
    for (final item in reversed) {
      if (test(item)) return item;
    }
    return null;
  }
}

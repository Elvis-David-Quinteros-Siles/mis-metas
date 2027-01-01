import 'package:equatable/equatable.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';

enum DayPart { morning, afternoon, night, anytime }

const everyDay = {1, 2, 3, 4, 5, 6, 7};

/// Días programados desde una fecha, de 1 (lunes) a 7 (domingo). Sin días, la
/// meta estaba en «Borradas» (RF-05.6) o en pausa (RF-26.3).
final class Schedule extends Equatable {
  const Schedule(this.effectiveFrom, this.days);

  /// Bit 0 = lunes … bit 6 = domingo, igual que en el servidor.
  factory Schedule.ofMask(LocalDate effectiveFrom, int mask) =>
      Schedule(effectiveFrom, {
        for (final day in everyDay)
          if (mask & (1 << (day - 1)) != 0) day,
      });

  final LocalDate effectiveFrom;
  final Set<int> days;

  int get daysMask => days.fold(0, (mask, day) => mask | (1 << (day - 1)));

  @override
  List<Object?> get props => [effectiveFrom, days];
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

  @override
  bool get stringify => false;
}

/// «8 vasos» (RF-20.1).
final class Quantity extends GoalMeasure {
  const Quantity(this.target, [this.unit]);

  final int target;
  final String? unit;

  @override
  List<Object?> get props => [target, unit];
}

/// Minutos de temporizador (RF-21.1).
final class Minutes extends GoalMeasure {
  const Minutes(this.minutes);

  final int minutes;

  @override
  List<Object?> get props => [minutes];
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

  /// La cantidad por alcanzar en el día, si tiene.
  int? get target => switch (measure) {
    Quantity(:final target) => target,
    _ => null,
  };

  GoalDetails withPhoto(String? photoId) => GoalDetails(
    text: text,
    dayPart: dayPart,
    cue: cue,
    why: why,
    minimalVersion: minimalVersion,
    photoId: photoId,
    measure: measure,
    important: important,
    areaId: areaId,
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

  Set<int> daysOn(LocalDate date) =>
      schedules.lastWhereOrNull((s) => s.effectiveFrom <= date)?.days ??
      const {};

  bool isScheduledOn(LocalDate date) => daysOn(date).contains(date.weekday);

  bool isExpired(DateTime now) =>
      deletedAt != null && !now.isBefore(deletedAt!.add(trashTime));

  Goal withDetails(GoalDetails details) => _copy(details: details);

  Goal restarted(LocalDate today) => _copy(restartedOn: today);

  /// Los días de esa fecha o, si está en pausa, los que tendrá al volver.
  Set<int> plannedDays(LocalDate date) => daysOn(date).isNotEmpty
      ? daysOn(date)
      : schedules
                .where((s) => s.effectiveFrom > date && s.days.isNotEmpty)
                .firstOrNull
                ?.days ??
            const {};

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
  Goal reschedule(Set<int> days, LocalDate from, {required LocalDate today}) =>
      _copy(
        schedules: [
          ...schedules.where((s) => s.effectiveFrom < from),
          Schedule(from, days),
          ...schedules.where(
            (s) => s.effectiveFrom > from && s.effectiveFrom <= today,
          ),
        ],
      );

  /// Detrás de la pausa queda un horario con los días que tenía, para no
  /// perderlos. El servidor aplica la misma regla.
  Goal paused(GoalPause pause) => _copy(
    schedules: [
      ...schedules.where((s) => s.effectiveFrom < pause.from),
      Schedule(pause.from, const {}),
      Schedule(pause.until?.addDays(1) ?? never, plannedDays(pause.from)),
    ],
  );

  Goal resumed(LocalDate today) => pauseAt(today) == null
      ? this
      : reschedule(plannedDays(today), today, today: today);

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
        Schedule(today, daysOn(today)),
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

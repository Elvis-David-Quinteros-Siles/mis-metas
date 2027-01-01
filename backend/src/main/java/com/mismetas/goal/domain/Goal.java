package com.mismetas.goal.domain;

import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Set;
import java.util.TreeMap;
import java.util.UUID;

/** {@code schedules} va en orden de fecha; el primero empieza el día de la creación. */
public record Goal(
    UUID id,
    UUID userId,
    GoalDetails details,
    List<Schedule> schedules,
    LocalDate createdOn,
    Instant deletedAt,
    LocalDate restartedOn,
    int revision) {

  public static final Duration TRASH_TIME = Duration.ofDays(30);

  /** Cuándo vuelve una meta en pausa sin fecha final. */
  public static final LocalDate NEVER = LocalDate.of(9999, 12, 31);

  private static final int LONGEST_PAUSE_YEARS = 10;
  private static final LocalDate EARLIEST = LocalDate.of(2000, 1, 1);

  public Goal {
    schedules = List.copyOf(schedules);
  }

  /** {@code latest} es la fecha más adelantada del mundo en este momento (S-05). */
  public static Goal create(
      UUID id,
      UUID userId,
      GoalDetails details,
      Rhythm rhythm,
      LocalDate createdOn,
      LocalDate latest) {
    requireDate("effectiveFrom", createdOn, EARLIEST, latest);
    var schedules = List.of(new Schedule(createdOn, rhythm));
    return new Goal(id, userId, details, schedules, createdOn, null, null, 0);
  }

  public String text() {
    return details.text();
  }

  public Goal withDetails(GoalDetails newDetails) {
    return new Goal(id, userId, newDetails, schedules, createdOn, deletedAt, restartedOn, revision);
  }

  public Goal withRevision(int newRevision) {
    return new Goal(id, userId, details, schedules, createdOn, deletedAt, restartedOn, newRevision);
  }

  /**
   * Lo que estaba previsto después de {@code today} deja de valer: cambiar los días de una meta en
   * pausa la reanuda (S-119). Lo que toque las veces por semana puede empezar el lunes siguiente
   * (RF-27.7).
   */
  public Goal reschedule(
      Rhythm rhythm, LocalDate effectiveFrom, LocalDate today, LocalDate latest) {
    var byDate = schedulesByDate();
    var current = byDate.floorEntry(today);
    var canWait = rhythm.isWeekly() || current != null && current.getValue().weeklyTimes() != null;
    requireDate("effectiveFrom", effectiveFrom, createdOn, canWait ? latest.plusDays(7) : latest);
    byDate.tailMap(today, false).clear();
    byDate.put(effectiveFrom, new Schedule(effectiveFrom, rhythm));
    return withSchedules(byDate, deletedAt);
  }

  /**
   * Sin días desde {@code from} hasta {@code until}, los dos incluidos (RF-26.1). Detrás queda un
   * horario con el ritmo que tenía, para no perderlo. Puede empezar mañana, si hoy ya se cumplió
   * (S-123).
   *
   * @param until nulo si no tiene fecha final
   */
  public Goal paused(LocalDate from, LocalDate until, LocalDate latest) {
    requireDate("pause", from, createdOn, latest.plusDays(1));
    if (until != null) {
      requireDate("pause", until, from, from.plusYears(LONGEST_PAUSE_YEARS));
    }
    var byDate = schedulesByDate();
    var rhythm = plannedRhythm(byDate);
    byDate.tailMap(from, true).clear();
    byDate.put(from, new Schedule(from, Set.of()));
    var back = until == null ? NEVER : until.plusDays(1);
    byDate.put(back, new Schedule(back, rhythm));
    return withSchedules(byDate, deletedAt);
  }

  /** El último elegido, aunque empiece el lunes o al terminar la pausa (S-126). */
  private static Rhythm plannedRhythm(TreeMap<LocalDate, Schedule> byDate) {
    return byDate.descendingMap().values().stream()
        .filter(schedule -> !schedule.days().isEmpty())
        .findFirst()
        .map(schedule -> new Rhythm(schedule.days(), schedule.weeklyTimes()))
        .orElseThrow(() -> new InvalidGoalException("pause"));
  }

  /** «Empezar de nuevo»: la racha cuenta desde esa fecha (RF-16.6). */
  public Goal restarted(LocalDate date, LocalDate latest) {
    requireDate("restartedOn", date, createdOn, latest);
    return new Goal(id, userId, details, schedules, createdOn, deletedAt, date, revision);
  }

  public boolean isScheduledOn(LocalDate date) {
    var current = schedulesByDate().floorEntry(date);
    return current != null && current.getValue().days().contains(date.getDayOfWeek());
  }

  public Goal deleted(Instant at) {
    return deletedAt != null
        ? this
        : new Goal(id, userId, details, schedules, createdOn, at, restartedOn, revision);
  }

  public boolean isExpired(Instant now) {
    return deletedAt != null && !now.isBefore(deletedAt.plus(TRASH_TIME));
  }

  /**
   * Los días que pasó en «Borradas» quedan sin programar (RF-05.6, S-26).
   *
   * @param fulfilledThatDay si la meta se cumplió el mismo día en que se borró
   */
  public Goal restored(LocalDate deletedOn, boolean fulfilledThatDay, LocalDate today) {
    if (deletedAt == null) {
      return this;
    }
    var byDate = schedulesByDate();
    var pause = fulfilledThatDay ? deletedOn.plusDays(1) : deletedOn;
    if (pause.isBefore(createdOn)) {
      pause = createdOn;
    }
    if (pause.isBefore(today)) {
      var current = byDate.floorEntry(today).getValue();
      byDate.subMap(pause, true, today, true).clear();
      byDate.put(pause, new Schedule(pause, Set.of()));
      byDate.put(today, new Schedule(today, current.days(), current.weeklyTimes()));
    }
    return withSchedules(byDate, null);
  }

  private TreeMap<LocalDate, Schedule> schedulesByDate() {
    var byDate = new TreeMap<LocalDate, Schedule>();
    schedules.forEach(s -> byDate.put(s.effectiveFrom(), s));
    return byDate;
  }

  private Goal withSchedules(TreeMap<LocalDate, Schedule> byDate, Instant newDeletedAt) {
    var ordered = List.copyOf(byDate.values());
    return new Goal(id, userId, details, ordered, createdOn, newDeletedAt, restartedOn, revision);
  }

  private static void requireDate(
      String field, LocalDate date, LocalDate earliest, LocalDate latest) {
    if (date == null || date.isBefore(earliest) || date.isAfter(latest)) {
      throw new InvalidGoalException(field);
    }
  }

  @Override
  public String toString() {
    return "Goal[" + id + "]";
  }
}

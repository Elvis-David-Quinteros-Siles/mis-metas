package com.mismetas.goal.domain;

import java.time.DayOfWeek;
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
      Set<DayOfWeek> days,
      LocalDate createdOn,
      LocalDate latest) {
    requireDays(days);
    requireDate("effectiveFrom", createdOn, EARLIEST, latest);
    var schedules = List.of(new Schedule(createdOn, days));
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
   * pausa la reanuda (S-119).
   */
  public Goal reschedule(
      Set<DayOfWeek> days, LocalDate effectiveFrom, LocalDate today, LocalDate latest) {
    requireDays(days);
    requireDate("effectiveFrom", effectiveFrom, createdOn, latest);
    var byDate = schedulesByDate();
    byDate.tailMap(today, false).clear();
    byDate.put(effectiveFrom, new Schedule(effectiveFrom, days));
    return withSchedules(byDate, deletedAt);
  }

  /**
   * Sin días desde {@code from} hasta {@code until}, los dos incluidos (RF-26.1). Detrás queda un
   * horario con los días que tenía, para no perderlos. Puede empezar mañana, si hoy ya se cumplió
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
    var days = plannedDays(byDate, from);
    byDate.tailMap(from, true).clear();
    byDate.put(from, new Schedule(from, Set.of()));
    var back = until == null ? NEVER : until.plusDays(1);
    byDate.put(back, new Schedule(back, days));
    return withSchedules(byDate, deletedAt);
  }

  /** Los de esa fecha o, si está en pausa, los que tendrá al volver. */
  private static Set<DayOfWeek> plannedDays(TreeMap<LocalDate, Schedule> byDate, LocalDate date) {
    return byDate.tailMap(byDate.floorKey(date), true).values().stream()
        .map(Schedule::days)
        .filter(days -> !days.isEmpty())
        .findFirst()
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
      var days = byDate.floorEntry(today).getValue().days();
      byDate.subMap(pause, true, today, true).clear();
      byDate.put(pause, new Schedule(pause, Set.of()));
      byDate.put(today, new Schedule(today, days));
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

  private static void requireDays(Set<DayOfWeek> days) {
    if (days == null || days.isEmpty()) {
      throw new InvalidGoalException("days");
    }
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

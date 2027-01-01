package com.mismetas.ai.domain;

import com.mismetas.ai.domain.CompanionGoal.Traits;
import com.mismetas.goal.domain.CheckIn;
import com.mismetas.goal.domain.CheckInStatus;
import com.mismetas.goal.domain.Goal;
import com.mismetas.goal.domain.Schedule;
import java.time.DayOfWeek;
import java.time.LocalDate;
import java.time.temporal.TemporalAdjusters;
import java.util.List;
import java.util.Optional;
import java.util.Set;
import java.util.function.Predicate;
import java.util.stream.IntStream;
import java.util.stream.Stream;

/**
 * Las metas activas y los últimos 7 días, contando hoy. Decide qué se cuenta a la IA: las que están
 * en pausa, no, y de una de veces por semana o un hábito para dejar, solo lo cumplido (S-121).
 */
public record GoalWeek(
    List<Goal> goals, List<CheckIn> checkIns, Set<LocalDate> restDays, LocalDate today) {

  public static final int DAYS = 7;

  public GoalWeek {
    goals = goals.stream().filter(goal -> !currentDays(goal, today).isEmpty()).toList();
    checkIns = List.copyOf(checkIns);
    restDays = Set.copyOf(restDays);
  }

  /** Para conversar y resumir (P-25). El número de una meta es su lugar en {@link #goals}. */
  public CompanionContext conversation() {
    return context(goals, false);
  }

  /** Para ordenar el día (P-29). El número de una meta es su lugar en {@link #due}. */
  public CompanionContext day() {
    return context(due(), true);
  }

  /**
   * Las que tocan hoy y siguen sin cumplir. Sin los hábitos para dejar ni las de veces por semana
   * que ya llegaron (S-121).
   */
  public List<Goal> due() {
    if (restDays.contains(today)) {
      return List.of();
    }
    return goals.stream()
        .filter(goal -> goal.isScheduledOn(today) && !goal.details().quitting())
        .filter(goal -> !fulfilled(goal, today) && !skipped(goal, today))
        .filter(goal -> !isWeekComplete(goal))
        .toList();
  }

  private boolean isWeekComplete(Goal goal) {
    var times = weeklyTimesOn(goal, today);
    var monday = today.with(TemporalAdjusters.previousOrSame(DayOfWeek.MONDAY));
    return times != null
        && monday.datesUntil(today.plusDays(1)).filter(day -> fulfilled(goal, day)).count()
            >= times;
  }

  private CompanionContext context(List<Goal> chosen, boolean withTraits) {
    return new CompanionContext(
        IntStream.range(0, chosen.size())
            .mapToObj(i -> companionGoal(i + 1, chosen.get(i), withTraits))
            .toList());
  }

  private CompanionGoal companionGoal(int number, Goal goal, boolean withTraits) {
    var details = goal.details();
    var traits =
        new Traits(
            details.measure().durationMinutes(),
            details.important(),
            details.minimalVersion() != null);
    return new CompanionGoal(
        number,
        goal.text(),
        currentDays(goal, today),
        details.dayPart(),
        (int) week(goal).filter(day -> fulfilled(goal, day)).count(),
        (int) week(goal).filter(day -> counts(goal, day)).count(),
        withTraits ? traits : null);
  }

  /** «Empezar de nuevo» deja atrás los días anteriores (S-85). */
  private Stream<LocalDate> week(Goal goal) {
    return today
        .minusDays(DAYS - 1L)
        .datesUntil(today.plusDays(1))
        .filter(day -> goal.restartedOn() == null || !day.isBefore(goal.restartedOn()));
  }

  private boolean counts(Goal goal, LocalDate day) {
    if (fulfilled(goal, day)) {
      return true;
    }
    return !day.equals(today)
        && !goal.details().quitting()
        && weeklyTimesOn(goal, day) == null
        && goal.isScheduledOn(day)
        && !restDays.contains(day)
        && !skipped(goal, day);
  }

  private static Set<DayOfWeek> currentDays(Goal goal, LocalDate today) {
    return scheduleOn(goal, today).days();
  }

  private static Integer weeklyTimesOn(Goal goal, LocalDate day) {
    return scheduleOn(goal, day).weeklyTimes();
  }

  private static Schedule scheduleOn(Goal goal, LocalDate day) {
    return goal.schedules().stream()
        .filter(schedule -> !schedule.effectiveFrom().isAfter(day))
        .reduce((_, last) -> last)
        .orElse(goal.schedules().getFirst());
  }

  private boolean fulfilled(Goal goal, LocalDate day) {
    return on(goal, day).filter(c -> c.status() != CheckInStatus.NONE).isPresent();
  }

  private boolean skipped(Goal goal, LocalDate day) {
    return on(goal, day).filter(CheckIn::skipped).isPresent();
  }

  private Optional<CheckIn> on(Goal goal, LocalDate day) {
    Predicate<CheckIn> sameGoal = checkIn -> checkIn.goalId().equals(goal.id());
    return checkIns.stream()
        .filter(sameGoal.and(checkIn -> checkIn.localDate().equals(day)))
        .findFirst();
  }

  @Override
  public String toString() {
    return "GoalWeek[oculto]";
  }
}

package com.mismetas.ai.application.service;

import com.mismetas.ai.application.port.in.CompanionReply;
import com.mismetas.ai.application.port.in.CompanionReply.Status;
import com.mismetas.ai.application.port.in.CompanionUseCase;
import com.mismetas.ai.application.port.out.AiUsagePort;
import com.mismetas.ai.application.port.out.CoachUnavailableException;
import com.mismetas.ai.application.port.out.CompanionPort;
import com.mismetas.ai.application.service.DailyAllowance.Outcome.Answered;
import com.mismetas.ai.application.service.DailyAllowance.Outcome.Limit;
import com.mismetas.ai.application.service.DailyAllowance.Outcome.Unavailable;
import com.mismetas.ai.domain.ChatAnswer;
import com.mismetas.ai.domain.ChatAnswer.NeedsSupport;
import com.mismetas.ai.domain.ChatAnswer.Proposal;
import com.mismetas.ai.domain.ChatAnswer.Reply;
import com.mismetas.ai.domain.Conversation;
import com.mismetas.ai.domain.GoalSuggestion;
import com.mismetas.ai.domain.GoalWeek;
import com.mismetas.ai.domain.PlannedGoal;
import com.mismetas.ai.domain.WeekSummary;
import com.mismetas.goal.application.port.out.GoalWeekPort;
import com.mismetas.goal.domain.Goal;
import com.mismetas.goal.domain.InvalidGoalException;
import com.mismetas.goal.domain.Measure;
import com.mismetas.shared.application.port.out.ClockPort;
import com.mismetas.shared.application.port.out.UserTimeZonePort;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.UUID;
import java.util.function.Function;
import java.util.function.Supplier;
import java.util.stream.Stream;

/** Sin transacción: la respuesta de la IA tarda y no debe ocupar una conexión a la base. */
public class CompanionService implements CompanionUseCase {

  private static final int MAX_MINUTES = 720;

  private final CompanionPort companion;
  private final GoalWeekPort weeks;
  private final DailyAllowance allowance;

  public CompanionService(
      CompanionPort companion,
      GoalWeekPort weeks,
      AiUsagePort usage,
      UserTimeZonePort zones,
      ClockPort clock,
      int dailyLimit) {
    this.companion = companion;
    this.weeks = weeks;
    this.allowance = new DailyAllowance(usage, zones, clock, dailyLimit);
  }

  @Override
  public CompanionReply<Chat> chat(UUID userId, Conversation conversation) {
    var week = week(userId);
    return switch (allowance.ask(userId, () -> companion.chat(week.conversation(), conversation))) {
      case Answered<ChatAnswer>(Reply(var text, var proposals), var left) ->
          answered(new Chat(text, proposals(proposals, week.goals())), left);
      case Answered<ChatAnswer>(NeedsSupport(), var left) ->
          new CompanionReply<>(Status.NEEDS_SUPPORT, null, left);
      case Limit<ChatAnswer>(var left) -> new CompanionReply<>(Status.LIMIT, null, left);
      case Unavailable<ChatAnswer>(var left) ->
          new CompanionReply<>(Status.UNAVAILABLE, null, left);
    };
  }

  @Override
  public CompanionReply<WeekSummary> summarizeWeek(UUID userId) {
    var week = week(userId);
    if (week.goals().isEmpty()) {
      return new CompanionReply<>(Status.UNAVAILABLE, null, remainingToday(userId));
    }
    return ask(userId, () -> companion.summarizeWeek(week.conversation()), Function.identity());
  }

  @Override
  public CompanionReply<List<DayStep>> planDay(UUID userId, int minutes) {
    if (minutes < 1 || minutes > MAX_MINUTES) {
      throw new InvalidGoalException("minutes");
    }
    var week = week(userId);
    var due = week.due();
    if (due.isEmpty()) {
      return answered(List.of(), remainingToday(userId));
    }
    return ask(
        userId,
        () -> {
          var plan = companion.planDay(week.day(), minutes);
          if (plan.stream().noneMatch(step -> exists(step.goalNumber(), due))) {
            throw new CoachUnavailableException();
          }
          return plan;
        },
        plan -> steps(plan, due));
  }

  @Override
  public int remainingToday(UUID userId) {
    return allowance.remainingToday(userId);
  }

  private <T, R> CompanionReply<R> ask(
      UUID userId, Supplier<T> question, Function<T, R> translate) {
    return switch (allowance.ask(userId, question)) {
      case Answered<T>(var answer, var left) -> answered(translate.apply(answer), left);
      case Limit<T>(var left) -> new CompanionReply<>(Status.LIMIT, null, left);
      case Unavailable<T>(var left) -> new CompanionReply<>(Status.UNAVAILABLE, null, left);
    };
  }

  private static <T> CompanionReply<T> answered(T value, int left) {
    return new CompanionReply<>(Status.ANSWERED, value, left);
  }

  /** La IA puede inventar un número de meta: esa propuesta se descarta. */
  private static List<ProposedGoal> proposals(List<Proposal> proposals, List<Goal> goals) {
    return proposals.stream()
        .filter(p -> p.goalNumber() == null || exists(p.goalNumber(), goals))
        .map(p -> {
          if (p.goalNumber() == null) {
            return new ProposedGoal(null, p.suggestion());
          }
          var goal = goals.get(p.goalNumber() - 1);
          return new ProposedGoal(goal.id(), change(goal, p.suggestion()));
        })
        .toList();
  }

  /**
   * Un cambio es de texto, rutina o versión mínima: conserva los días y el momento. Con cantidad o
   * duración conserva también el texto, para que no la contradiga (S-104).
   */
  private static GoalSuggestion change(Goal goal, GoalSuggestion suggestion) {
    var days = goal.schedules().getLast().days();
    var measured = !goal.details().measure().equals(Measure.NONE);
    return new GoalSuggestion(
        measured ? goal.text() : suggestion.text(),
        days,
        goal.details().dayPart(),
        suggestion.cue(),
        suggestion.minimalVersion());
  }

  /** Cada meta una sola vez; las que la IA olvidó van al final. */
  private static List<DayStep> steps(List<PlannedGoal> plan, List<Goal> due) {
    var steps = new LinkedHashMap<UUID, DayStep>();
    plan.stream()
        .filter(step -> exists(step.goalNumber(), due))
        .forEach(step -> {
          var goal = due.get(step.goalNumber() - 1);
          var minimal = step.useMinimal() && goal.details().minimalVersion() != null;
          steps.putIfAbsent(goal.id(), new DayStep(goal.id(), minimal));
        });
    var forgotten =
        due.stream()
            .filter(goal -> !steps.containsKey(goal.id()))
            .map(goal -> new DayStep(goal.id(), false));
    return Stream.concat(steps.values().stream(), forgotten).toList();
  }

  private static boolean exists(int number, List<Goal> goals) {
    return number >= 1 && number <= goals.size();
  }

  private GoalWeek week(UUID userId) {
    var today = allowance.today(userId);
    var from = today.minusDays(GoalWeek.DAYS - 1L);
    return new GoalWeek(
        weeks.activeGoals(userId),
        weeks.checkIns(userId, from, today),
        weeks.restDays(userId, from, today),
        today);
  }
}

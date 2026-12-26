package com.mismetas.ai.application.service;

import com.mismetas.ai.application.port.in.CoachReply;
import com.mismetas.ai.application.port.in.CoachReply.Status;
import com.mismetas.ai.application.port.in.CoachUseCase;
import com.mismetas.ai.application.port.out.AiUsagePort;
import com.mismetas.ai.application.port.out.CoachUnavailableException;
import com.mismetas.ai.application.port.out.GoalCoachPort;
import com.mismetas.ai.domain.CoachAnswer;
import com.mismetas.ai.domain.CoachAnswer.NeedsSupport;
import com.mismetas.ai.domain.CoachAnswer.Proposals;
import com.mismetas.ai.domain.GoalSuggestion;
import com.mismetas.ai.domain.RoughGoal;
import com.mismetas.ai.domain.Wish;
import com.mismetas.shared.application.port.out.ClockPort;
import com.mismetas.shared.application.port.out.UserTimeZonePort;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;
import java.util.function.Supplier;

/** Sin transacción: la respuesta de la IA tarda y no debe ocupar una conexión a la base. */
public class CoachService implements CoachUseCase {

  private final GoalCoachPort coach;
  private final AiUsagePort usage;
  private final UserTimeZonePort zones;
  private final ClockPort clock;
  private final int dailyLimit;

  public CoachService(
      GoalCoachPort coach,
      AiUsagePort usage,
      UserTimeZonePort zones,
      ClockPort clock,
      int dailyLimit) {
    this.coach = coach;
    this.usage = usage;
    this.zones = zones;
    this.clock = clock;
    this.dailyLimit = dailyLimit;
  }

  @Override
  public CoachReply suggest(UUID userId, Wish wish) {
    return ask(userId, () -> coach.suggest(wish));
  }

  @Override
  public CoachReply improve(UUID userId, RoughGoal goal) {
    return ask(userId, () -> coach.improve(goal));
  }

  @Override
  public int remainingToday(UUID userId) {
    return remaining(userId, today(userId));
  }

  private CoachReply ask(UUID userId, Supplier<CoachAnswer> question) {
    var today = today(userId);
    if (!usage.take(userId, today, dailyLimit)) {
      return reply(Status.LIMIT, List.of(), userId, today);
    }
    CoachAnswer answer;
    try {
      answer = question.get();
    } catch (CoachUnavailableException e) {
      usage.giveBack(userId, today);
      return reply(Status.UNAVAILABLE, List.of(), userId, today);
    } catch (RuntimeException e) {
      usage.giveBack(userId, today);
      throw e;
    }
    return switch (answer) {
      case Proposals(var suggestions) -> reply(Status.PROPOSED, suggestions, userId, today);
      case NeedsSupport() -> reply(Status.NEEDS_SUPPORT, List.of(), userId, today);
    };
  }

  private CoachReply reply(
      Status status, List<GoalSuggestion> suggestions, UUID userId, LocalDate today) {
    return new CoachReply(status, suggestions, remaining(userId, today));
  }

  private int remaining(UUID userId, LocalDate date) {
    // El límite pudo bajar durante el día.
    return Math.max(0, dailyLimit - usage.used(userId, date));
  }

  private LocalDate today(UUID userId) {
    return LocalDate.ofInstant(clock.now(), zones.timeZone(userId));
  }
}

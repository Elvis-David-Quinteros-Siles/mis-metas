package com.mismetas.ai.application.service;

import com.mismetas.ai.application.port.in.CoachReply;
import com.mismetas.ai.application.port.in.CoachReply.Status;
import com.mismetas.ai.application.port.in.CoachUseCase;
import com.mismetas.ai.application.port.out.AiUsagePort;
import com.mismetas.ai.application.port.out.GoalCoachPort;
import com.mismetas.ai.application.service.DailyAllowance.Outcome.Answered;
import com.mismetas.ai.application.service.DailyAllowance.Outcome.Limit;
import com.mismetas.ai.application.service.DailyAllowance.Outcome.Unavailable;
import com.mismetas.ai.domain.CoachAnswer;
import com.mismetas.ai.domain.CoachAnswer.NeedsSupport;
import com.mismetas.ai.domain.CoachAnswer.Proposals;
import com.mismetas.ai.domain.RoughGoal;
import com.mismetas.ai.domain.Wish;
import com.mismetas.shared.application.port.out.ClockPort;
import com.mismetas.shared.application.port.out.UserTimeZonePort;
import java.util.List;
import java.util.UUID;
import java.util.function.Supplier;

/** Sin transacción: la respuesta de la IA tarda y no debe ocupar una conexión a la base. */
public class CoachService implements CoachUseCase {

  private final GoalCoachPort coach;
  private final DailyAllowance allowance;

  public CoachService(
      GoalCoachPort coach,
      AiUsagePort usage,
      UserTimeZonePort zones,
      ClockPort clock,
      int dailyLimit) {
    this.coach = coach;
    this.allowance = new DailyAllowance(usage, zones, clock, dailyLimit);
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
    return allowance.remainingToday(userId);
  }

  private CoachReply ask(UUID userId, Supplier<CoachAnswer> question) {
    return switch (allowance.ask(userId, question)) {
      case Answered<CoachAnswer>(Proposals(var suggestions), var left) ->
          new CoachReply(Status.PROPOSED, suggestions, left);
      case Answered<CoachAnswer>(NeedsSupport(), var left) ->
          new CoachReply(Status.NEEDS_SUPPORT, List.of(), left);
      case Limit<CoachAnswer>(var left) -> new CoachReply(Status.LIMIT, List.of(), left);
      case Unavailable<CoachAnswer>(var left) ->
          new CoachReply(Status.UNAVAILABLE, List.of(), left);
    };
  }
}

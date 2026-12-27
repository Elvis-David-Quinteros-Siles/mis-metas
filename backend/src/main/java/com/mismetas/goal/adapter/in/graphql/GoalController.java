package com.mismetas.goal.adapter.in.graphql;

import com.mismetas.goal.adapter.in.graphql.GoalInputs.AmountInput;
import com.mismetas.goal.adapter.in.graphql.GoalInputs.CheckInInput;
import com.mismetas.goal.adapter.in.graphql.GoalInputs.CreateGoalInput;
import com.mismetas.goal.adapter.in.graphql.GoalInputs.UpdateGoalInput;
import com.mismetas.goal.application.port.in.GoalResult;
import com.mismetas.goal.application.port.in.GoalUseCase;
import com.mismetas.goal.domain.CheckIn;
import com.mismetas.goal.domain.Goal;
import com.mismetas.goal.domain.InvalidGoalException;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import java.util.function.Supplier;
import org.springframework.graphql.data.method.annotation.Argument;
import org.springframework.graphql.data.method.annotation.MutationMapping;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.stereotype.Controller;

@Controller
class GoalController {

  record GoalPayload(Goal goal, List<UserError> errors) {}

  record CheckInPayload(CheckIn checkIn, List<UserError> errors) {}

  private final GoalUseCase goals;

  GoalController(GoalUseCase goals) {
    this.goals = goals;
  }

  @MutationMapping
  GoalPayload createGoal(
      @AuthenticationPrincipal Jwt token,
      @Argument UUID operationId,
      @Argument CreateGoalInput input) {
    return payload(() -> goals.create(userId(token), operationId, input.toCommand()));
  }

  @MutationMapping
  GoalPayload updateGoal(
      @AuthenticationPrincipal Jwt token,
      @Argument UUID operationId,
      @Argument UpdateGoalInput input) {
    return payload(() -> goals.update(userId(token), operationId, input.toCommand()));
  }

  @MutationMapping
  GoalPayload deleteGoal(
      @AuthenticationPrincipal Jwt token, @Argument UUID operationId, @Argument UUID id) {
    return payload(() -> goals.delete(userId(token), operationId, id));
  }

  @MutationMapping
  GoalPayload restoreGoal(
      @AuthenticationPrincipal Jwt token, @Argument UUID operationId, @Argument UUID id) {
    return payload(() -> goals.restore(userId(token), operationId, id));
  }

  @MutationMapping
  CheckInPayload recordCheckIn(
      @AuthenticationPrincipal Jwt token,
      @Argument UUID operationId,
      @Argument CheckInInput input) {
    return checkInPayload(() -> goals.recordCheckIn(userId(token), operationId, input.toCommand()));
  }

  @MutationMapping
  CheckInPayload addAmount(
      @AuthenticationPrincipal Jwt token, @Argument UUID operationId, @Argument AmountInput input) {
    return checkInPayload(() -> goals.addAmount(userId(token), operationId, input.toCommand()));
  }

  private static CheckInPayload checkInPayload(Supplier<Optional<CheckIn>> action) {
    try {
      return action
          .get()
          .map(checkIn -> new CheckInPayload(checkIn, List.of()))
          .orElseGet(() -> new CheckInPayload(null, List.of(UserError.NOT_FOUND)));
    } catch (InvalidGoalException e) {
      return new CheckInPayload(null, List.of(UserError.of(e)));
    }
  }

  private static GoalPayload payload(Supplier<GoalResult> action) {
    try {
      return switch (action.get()) {
        case GoalResult.Saved(var goal) -> new GoalPayload(goal, List.of());
        case GoalResult.Conflict(var goal) -> new GoalPayload(goal, List.of(UserError.CONFLICT));
        case GoalResult.NotFound() -> new GoalPayload(null, List.of(UserError.NOT_FOUND));
      };
    } catch (InvalidGoalException e) {
      return new GoalPayload(null, List.of(UserError.of(e)));
    }
  }

  private static UUID userId(Jwt token) {
    return UUID.fromString(token.getSubject());
  }
}

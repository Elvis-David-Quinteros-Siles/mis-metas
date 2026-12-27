package com.mismetas.progress.adapter.in.graphql;

import com.mismetas.goal.domain.InvalidGoalException;
import com.mismetas.progress.application.port.in.ProgressUseCase;
import com.mismetas.progress.application.port.in.ProgressUseCase.EndChallengeCommand;
import com.mismetas.progress.application.port.in.ProgressUseCase.SaveRewardCommand;
import com.mismetas.progress.application.port.in.ProgressUseCase.StartChallengeCommand;
import com.mismetas.progress.domain.Challenge;
import com.mismetas.progress.domain.Reward;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import java.util.function.BiFunction;
import java.util.function.Supplier;
import org.springframework.graphql.data.method.annotation.Argument;
import org.springframework.graphql.data.method.annotation.MutationMapping;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.stereotype.Controller;

@Controller
class ProgressController {

  record ProgressError(String code, String message, String field) {}

  record ChallengePayload(Challenge challenge, List<ProgressError> errors) {}

  record RewardPayload(Reward reward, List<ProgressError> errors) {}

  private static final ProgressError NOT_FOUND =
      new ProgressError("NOT_FOUND", "No encontramos esa meta", null);

  private final ProgressUseCase progress;

  ProgressController(ProgressUseCase progress) {
    this.progress = progress;
  }

  @MutationMapping
  ChallengePayload startChallenge(
      @AuthenticationPrincipal Jwt token,
      @Argument UUID operationId,
      @Argument StartChallengeCommand input) {
    return answer(
        () -> progress.startChallenge(userId(token), operationId, input), ChallengePayload::new);
  }

  @MutationMapping
  ChallengePayload endChallenge(
      @AuthenticationPrincipal Jwt token,
      @Argument UUID operationId,
      @Argument EndChallengeCommand input) {
    return answer(
        () -> progress.endChallenge(userId(token), operationId, input), ChallengePayload::new);
  }

  @MutationMapping
  RewardPayload saveReward(
      @AuthenticationPrincipal Jwt token,
      @Argument UUID operationId,
      @Argument SaveRewardCommand input) {
    return answer(() -> progress.saveReward(userId(token), operationId, input), RewardPayload::new);
  }

  private static UUID userId(Jwt token) {
    return UUID.fromString(token.getSubject());
  }

  private static <T, P> P answer(
      Supplier<Optional<T>> action, BiFunction<T, List<ProgressError>, P> payload) {
    try {
      return action
          .get()
          .map(saved -> payload.apply(saved, List.of()))
          .orElseGet(() -> payload.apply(null, List.of(NOT_FOUND)));
    } catch (InvalidGoalException e) {
      var error = new ProgressError("VALIDATION", "Revisa este dato", e.field());
      return payload.apply(null, List.of(error));
    }
  }
}

package com.mismetas.goal.adapter.in.graphql;

import com.mismetas.goal.application.port.in.RestDayUseCase;
import com.mismetas.goal.domain.InvalidGoalException;
import com.mismetas.goal.domain.RestDay;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;
import org.springframework.graphql.data.method.annotation.Argument;
import org.springframework.graphql.data.method.annotation.MutationMapping;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.stereotype.Controller;

@Controller
class RestDayController {

  record RestDayInput(LocalDate localDate, boolean resting) {}

  record RestDayPayload(RestDay restDay, List<UserError> errors) {}

  private final RestDayUseCase restDays;

  RestDayController(RestDayUseCase restDays) {
    this.restDays = restDays;
  }

  @MutationMapping
  RestDayPayload setRestDay(
      @AuthenticationPrincipal Jwt token,
      @Argument UUID operationId,
      @Argument RestDayInput input) {
    var userId = UUID.fromString(token.getSubject());
    try {
      var saved = restDays.setRestDay(userId, operationId, input.localDate(), input.resting());
      return new RestDayPayload(saved, List.of());
    } catch (InvalidGoalException e) {
      return new RestDayPayload(null, List.of(UserError.of(e)));
    }
  }
}

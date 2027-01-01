package com.mismetas.planner.adapter.in.graphql;

import com.mismetas.goal.domain.InvalidGoalException;
import com.mismetas.planner.adapter.in.graphql.PlannerInputs.DayFocusInput;
import com.mismetas.planner.adapter.in.graphql.PlannerInputs.ProjectInput;
import com.mismetas.planner.adapter.in.graphql.PlannerInputs.ProjectStepInput;
import com.mismetas.planner.adapter.in.graphql.PlannerInputs.SpecialDateInput;
import com.mismetas.planner.adapter.in.graphql.PlannerInputs.TaskInput;
import com.mismetas.planner.application.port.in.PlannerUseCase;
import com.mismetas.planner.domain.DayFocus;
import com.mismetas.planner.domain.Project;
import com.mismetas.planner.domain.ProjectStep;
import com.mismetas.planner.domain.SpecialDate;
import com.mismetas.planner.domain.Task;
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
class PlannerController {

  record PlannerError(String code, String message, String field) {}

  record ProjectPayload(Project project, List<PlannerError> errors) {}

  record ProjectStepPayload(ProjectStep step, List<PlannerError> errors) {}

  record TaskPayload(Task task, List<PlannerError> errors) {}

  record SpecialDatePayload(SpecialDate specialDate, List<PlannerError> errors) {}

  record DayFocusPayload(DayFocus dayFocus, List<PlannerError> errors) {}

  private static final PlannerError NOT_FOUND =
      new PlannerError("NOT_FOUND", "No encontramos esa meta grande", null);

  private final PlannerUseCase planner;

  PlannerController(PlannerUseCase planner) {
    this.planner = planner;
  }

  @MutationMapping
  ProjectPayload saveProject(
      @AuthenticationPrincipal Jwt token,
      @Argument UUID operationId,
      @Argument ProjectInput input) {
    return answer(
        () -> Optional.of(planner.saveProject(operationId, input.toDomain(userId(token)))),
        ProjectPayload::new);
  }

  @MutationMapping
  ProjectStepPayload saveProjectStep(
      @AuthenticationPrincipal Jwt token,
      @Argument UUID operationId,
      @Argument ProjectStepInput input) {
    return answer(
        () -> planner.saveStep(operationId, input.toDomain(userId(token))),
        ProjectStepPayload::new);
  }

  @MutationMapping
  TaskPayload saveTask(
      @AuthenticationPrincipal Jwt token, @Argument UUID operationId, @Argument TaskInput input) {
    return answer(
        () -> Optional.of(planner.saveTask(operationId, input.toDomain(userId(token)))),
        TaskPayload::new);
  }

  @MutationMapping
  SpecialDatePayload saveSpecialDate(
      @AuthenticationPrincipal Jwt token,
      @Argument UUID operationId,
      @Argument SpecialDateInput input) {
    return answer(
        () -> Optional.of(planner.saveDate(operationId, input.toDomain(userId(token)))),
        SpecialDatePayload::new);
  }

  @MutationMapping
  DayFocusPayload setDayFocus(
      @AuthenticationPrincipal Jwt token,
      @Argument UUID operationId,
      @Argument DayFocusInput input) {
    return answer(
        () -> Optional.of(planner.saveFocus(operationId, input.toDomain(userId(token)))),
        DayFocusPayload::new);
  }

  private static UUID userId(Jwt token) {
    return UUID.fromString(token.getSubject());
  }

  private static <T, P> P answer(
      Supplier<Optional<T>> action, BiFunction<T, List<PlannerError>, P> payload) {
    try {
      return action
          .get()
          .map(saved -> payload.apply(saved, List.of()))
          .orElseGet(() -> payload.apply(null, List.of(NOT_FOUND)));
    } catch (InvalidGoalException e) {
      var error = new PlannerError("VALIDATION", "Revisa este dato", e.field());
      return payload.apply(null, List.of(error));
    }
  }
}

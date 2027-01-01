package com.mismetas.goal.adapter.in.graphql;

import com.mismetas.goal.application.port.in.AreaUseCase;
import com.mismetas.goal.domain.Area;
import com.mismetas.goal.domain.InvalidGoalException;
import java.util.List;
import java.util.UUID;
import org.springframework.graphql.data.method.annotation.Argument;
import org.springframework.graphql.data.method.annotation.MutationMapping;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.stereotype.Controller;

@Controller
class AreaController {

  record AreaInput(UUID id, String name, int style, Boolean removed) {

    Area toDomain(UUID userId) {
      return new Area(id, userId, name, style, Boolean.TRUE.equals(removed), 0);
    }

    @Override
    public String toString() {
      return "AreaInput[oculto]";
    }
  }

  record AreaPayload(Area area, List<UserError> errors) {}

  private final AreaUseCase areas;

  AreaController(AreaUseCase areas) {
    this.areas = areas;
  }

  @MutationMapping
  AreaPayload saveArea(
      @AuthenticationPrincipal Jwt token, @Argument UUID operationId, @Argument AreaInput input) {
    var userId = UUID.fromString(token.getSubject());
    try {
      return new AreaPayload(areas.saveArea(operationId, input.toDomain(userId)), List.of());
    } catch (InvalidGoalException e) {
      return new AreaPayload(null, List.of(UserError.of(e)));
    }
  }
}

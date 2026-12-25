package com.mismetas.sync.adapter.in.graphql;

import com.mismetas.sync.application.port.in.ChangeSet;
import com.mismetas.sync.application.port.in.ChangesUseCase;
import java.util.UUID;
import org.springframework.graphql.data.method.annotation.Argument;
import org.springframework.graphql.data.method.annotation.QueryMapping;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.stereotype.Controller;

@Controller
class ChangesController {

  private final ChangesUseCase changes;

  ChangesController(ChangesUseCase changes) {
    this.changes = changes;
  }

  @QueryMapping
  ChangeSet changes(
      @AuthenticationPrincipal Jwt token, @Argument int sinceRevision, @Argument int first) {
    return changes.changes(UUID.fromString(token.getSubject()), sinceRevision, first);
  }
}

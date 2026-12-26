package com.mismetas.reminder.adapter.in.graphql;

import com.mismetas.reminder.application.port.in.ReminderUseCase;
import com.mismetas.reminder.application.port.in.UpdateRemindersCommand;
import com.mismetas.reminder.domain.ReminderSettings;
import java.util.List;
import java.util.UUID;
import org.springframework.graphql.data.method.annotation.Argument;
import org.springframework.graphql.data.method.annotation.MutationMapping;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.stereotype.Controller;

@Controller
class ReminderController {

  record ReminderPayload(ReminderSettings reminders, List<ReminderError> errors) {}

  record ReminderError(String code, String message, String field) {}

  private static final ReminderError REUSED_OPERATION =
      new ReminderError("VALIDATION", "Revisa este dato", "operationId");

  private final ReminderUseCase reminders;

  ReminderController(ReminderUseCase reminders) {
    this.reminders = reminders;
  }

  @MutationMapping
  ReminderPayload updateReminders(
      @AuthenticationPrincipal Jwt token,
      @Argument UUID operationId,
      @Argument UpdateRemindersCommand input) {
    return reminders
        .update(UUID.fromString(token.getSubject()), operationId, input)
        .map(saved -> new ReminderPayload(saved, List.of()))
        .orElseGet(() -> new ReminderPayload(null, List.of(REUSED_OPERATION)));
  }
}

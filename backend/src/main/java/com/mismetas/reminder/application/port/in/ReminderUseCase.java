package com.mismetas.reminder.application.port.in;

import com.mismetas.reminder.domain.ReminderSettings;
import java.util.Optional;
import java.util.UUID;

public interface ReminderUseCase {

  /** Vacío si el {@code operationId} ya sirvió para otro cambio (S-27). */
  Optional<ReminderSettings> update(UUID userId, UUID operationId, UpdateRemindersCommand command);
}

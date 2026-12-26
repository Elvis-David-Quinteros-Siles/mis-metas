package com.mismetas.reminder.application.port.out;

import com.mismetas.reminder.domain.ReminderSettings;
import java.util.Optional;
import java.util.UUID;

public interface ReminderRepositoryPort {

  Optional<ReminderSettings> find(UUID userId);

  void save(ReminderSettings settings);
}

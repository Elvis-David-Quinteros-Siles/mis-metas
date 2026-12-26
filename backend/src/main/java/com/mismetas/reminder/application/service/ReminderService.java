package com.mismetas.reminder.application.service;

import com.mismetas.reminder.application.port.in.ReminderUseCase;
import com.mismetas.reminder.application.port.in.UpdateRemindersCommand;
import com.mismetas.reminder.application.port.out.ReminderRepositoryPort;
import com.mismetas.reminder.domain.ReminderSettings;
import com.mismetas.shared.application.port.out.ClockPort;
import com.mismetas.shared.application.port.out.SyncLogPort;
import com.mismetas.shared.application.port.out.SyncLogPort.AppliedOperation;
import com.mismetas.shared.application.port.out.SyncLogPort.EntityType;
import java.util.Optional;
import java.util.UUID;
import org.springframework.transaction.annotation.Transactional;

public class ReminderService implements ReminderUseCase {

  private final ReminderRepositoryPort reminders;
  private final SyncLogPort log;
  private final ClockPort clock;

  public ReminderService(ReminderRepositoryPort reminders, SyncLogPort log, ClockPort clock) {
    this.reminders = reminders;
    this.log = log;
    this.clock = clock;
  }

  @Override
  @Transactional
  public Optional<ReminderSettings> update(
      UUID userId, UUID operationId, UpdateRemindersCommand command) {
    log.lock(userId);
    // Hay una sola fila por persona: su id es el de la persona.
    var operation = new AppliedOperation(EntityType.REMINDERS, userId);
    var applied = log.findApplied(userId, operationId);
    if (applied.isPresent()) {
      return applied.filter(operation::equals).flatMap(a -> reminders.find(userId));
    }
    var settings =
        new ReminderSettings(
            userId,
            command.morningTime(),
            command.morningEnabled(),
            command.eveningTime(),
            command.eveningEnabled(),
            log.apply(userId, operationId, operation, clock.now()));
    reminders.save(settings);
    return Optional.of(settings);
  }
}

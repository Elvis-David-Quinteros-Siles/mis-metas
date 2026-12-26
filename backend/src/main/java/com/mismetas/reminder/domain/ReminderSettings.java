package com.mismetas.reminder.domain;

import java.time.LocalTime;
import java.util.Objects;
import java.util.UUID;

/** Horarios de los avisos de una persona. Los avisos los programa cada teléfono. */
public record ReminderSettings(
    UUID userId,
    LocalTime morningTime,
    boolean morningEnabled,
    LocalTime eveningTime,
    boolean eveningEnabled,
    int revision) {

  public ReminderSettings {
    Objects.requireNonNull(userId);
    Objects.requireNonNull(morningTime);
    Objects.requireNonNull(eveningTime);
  }
}

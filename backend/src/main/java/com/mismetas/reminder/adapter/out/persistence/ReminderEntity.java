package com.mismetas.reminder.adapter.out.persistence;

import com.mismetas.reminder.domain.ReminderSettings;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.LocalTime;
import java.util.UUID;

@Entity
@Table(name = "reminder_settings")
class ReminderEntity {

  @Id
  @Column(name = "user_id")
  private UUID userId;

  @Column(name = "morning_time")
  private LocalTime morningTime;

  @Column(name = "morning_enabled")
  private boolean morningEnabled;

  @Column(name = "evening_time")
  private LocalTime eveningTime;

  @Column(name = "evening_enabled")
  private boolean eveningEnabled;

  private int revision;

  protected ReminderEntity() {}

  ReminderEntity(ReminderSettings settings) {
    userId = settings.userId();
    morningTime = settings.morningTime();
    morningEnabled = settings.morningEnabled();
    eveningTime = settings.eveningTime();
    eveningEnabled = settings.eveningEnabled();
    revision = settings.revision();
  }

  ReminderSettings toDomain() {
    return new ReminderSettings(
        userId, morningTime, morningEnabled, eveningTime, eveningEnabled, revision);
  }
}

package com.mismetas.journal.adapter.out.persistence;

import com.mismetas.journal.domain.DayNote;
import com.mismetas.journal.domain.Mood;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Id;
import jakarta.persistence.IdClass;
import jakarta.persistence.Table;
import java.time.LocalDate;
import java.util.UUID;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

@Entity
@Table(name = "day_notes")
@IdClass(DayNoteEntity.Key.class)
class DayNoteEntity {

  record Key(UUID userId, LocalDate localDate) {}

  @Id
  @Column(name = "user_id")
  private UUID userId;

  @Id
  @Column(name = "local_date")
  private LocalDate localDate;

  private String text;

  @Enumerated(EnumType.STRING)
  @JdbcTypeCode(SqlTypes.VARCHAR)
  private Mood mood;

  private int revision;

  protected DayNoteEntity() {}

  DayNoteEntity(DayNote note) {
    userId = note.userId();
    localDate = note.localDate();
    text = note.text();
    mood = note.mood();
    revision = note.revision();
  }

  DayNote toDomain() {
    return new DayNote(userId, localDate, text, mood, revision);
  }
}

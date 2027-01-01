package com.mismetas.journal.adapter.out.persistence;

import com.mismetas.journal.domain.Letter;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.IdClass;
import jakarta.persistence.Table;
import java.time.LocalDate;
import java.util.UUID;

@Entity
@Table(name = "letters")
@IdClass(LetterEntity.Key.class)
class LetterEntity {

  record Key(UUID userId, UUID id) {}

  @Id
  @Column(name = "user_id")
  private UUID userId;

  @Id private UUID id;

  private String text;

  @Column(name = "written_on")
  private LocalDate writtenOn;

  @Column(name = "open_on")
  private LocalDate openOn;

  @Column(name = "opened_on")
  private LocalDate openedOn;

  private boolean removed;

  private int revision;

  protected LetterEntity() {}

  LetterEntity(Letter letter) {
    userId = letter.userId();
    id = letter.id();
    text = letter.text();
    writtenOn = letter.writtenOn();
    openOn = letter.openOn();
    openedOn = letter.openedOn();
    removed = letter.removed();
    revision = letter.revision();
  }

  Letter toDomain() {
    return new Letter(id, userId, text, writtenOn, openOn, openedOn, removed, revision);
  }
}

package com.mismetas.journal.adapter.out.persistence;

import com.mismetas.journal.domain.Win;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.IdClass;
import jakarta.persistence.Table;
import java.time.LocalDate;
import java.util.UUID;

@Entity
@Table(name = "wins")
@IdClass(WinEntity.Key.class)
class WinEntity {

  record Key(UUID userId, UUID id) {}

  @Id
  @Column(name = "user_id")
  private UUID userId;

  @Id private UUID id;

  private String text;

  @Column(name = "on_date")
  private LocalDate date;

  private boolean removed;

  private int revision;

  protected WinEntity() {}

  WinEntity(Win win) {
    userId = win.userId();
    id = win.id();
    text = win.text();
    date = win.date();
    removed = win.removed();
    revision = win.revision();
  }

  Win toDomain() {
    return new Win(id, userId, text, date, removed, revision);
  }
}

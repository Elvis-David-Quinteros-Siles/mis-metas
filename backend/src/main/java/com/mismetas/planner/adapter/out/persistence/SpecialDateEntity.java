package com.mismetas.planner.adapter.out.persistence;

import com.mismetas.planner.domain.SpecialDate;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.IdClass;
import jakarta.persistence.Table;
import java.time.LocalDate;
import java.util.UUID;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

@Entity
@Table(name = "special_dates")
@IdClass(SpecialDateEntity.Key.class)
class SpecialDateEntity {

  record Key(UUID userId, UUID id) {}

  @Id
  @Column(name = "user_id")
  private UUID userId;

  @Id private UUID id;

  private String name;

  @Column(name = "on_date")
  private LocalDate date;

  private boolean yearly;

  @JdbcTypeCode(SqlTypes.SMALLINT)
  @Column(name = "remind_before")
  private Integer remindBefore;

  private boolean removed;

  private int revision;

  protected SpecialDateEntity() {}

  SpecialDateEntity(SpecialDate special) {
    userId = special.userId();
    id = special.id();
    name = special.name();
    date = special.date();
    yearly = special.yearly();
    remindBefore = special.remindBefore();
    removed = special.removed();
    revision = special.revision();
  }

  SpecialDate toDomain() {
    return new SpecialDate(id, userId, name, date, yearly, remindBefore, removed, revision);
  }
}

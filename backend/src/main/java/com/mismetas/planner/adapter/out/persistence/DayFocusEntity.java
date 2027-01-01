package com.mismetas.planner.adapter.out.persistence;

import com.mismetas.planner.domain.DayFocus;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.IdClass;
import jakarta.persistence.Table;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

@Entity
@Table(name = "day_focus")
@IdClass(DayFocusEntity.Key.class)
class DayFocusEntity {

  record Key(UUID userId, LocalDate localDate) {}

  @Id
  @Column(name = "user_id")
  private UUID userId;

  @Id
  @Column(name = "local_date")
  private LocalDate localDate;

  @JdbcTypeCode(SqlTypes.ARRAY)
  @Column(name = "item_ids")
  private List<UUID> itemIds;

  private int revision;

  protected DayFocusEntity() {}

  DayFocusEntity(DayFocus focus) {
    userId = focus.userId();
    localDate = focus.localDate();
    itemIds = focus.itemIds();
    revision = focus.revision();
  }

  DayFocus toDomain() {
    return new DayFocus(userId, localDate, itemIds, revision);
  }
}

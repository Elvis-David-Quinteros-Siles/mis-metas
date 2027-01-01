package com.mismetas.goal.adapter.out.persistence;

import com.mismetas.goal.domain.Area;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.IdClass;
import jakarta.persistence.Table;
import java.util.UUID;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

@Entity
@Table(name = "areas")
@IdClass(AreaEntity.Key.class)
class AreaEntity {

  record Key(UUID userId, UUID id) {}

  @Id
  @Column(name = "user_id")
  private UUID userId;

  @Id private UUID id;

  private String name;

  @JdbcTypeCode(SqlTypes.SMALLINT)
  private int style;

  private boolean removed;
  private int revision;

  protected AreaEntity() {}

  AreaEntity(Area area) {
    userId = area.userId();
    id = area.id();
    name = area.name();
    style = area.style();
    removed = area.removed();
    revision = area.revision();
  }

  Area toDomain() {
    return new Area(id, userId, name, style, removed, revision);
  }
}

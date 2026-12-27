package com.mismetas.sync.adapter.out.persistence;

import com.mismetas.shared.application.port.out.SyncLogPort.AppliedOperation;
import com.mismetas.shared.application.port.out.SyncLogPort.EntityType;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Id;
import jakarta.persistence.IdClass;
import jakarta.persistence.Table;
import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

/** Nunca guarda textos de metas (P-07). */
@Entity
@Table(name = "applied_operations")
@IdClass(AppliedOperationEntity.Key.class)
class AppliedOperationEntity {

  record Key(UUID operationId, UUID userId) {}

  @Id
  @Column(name = "operation_id")
  private UUID operationId;

  @Id
  @Column(name = "user_id")
  private UUID userId;

  @Enumerated(EnumType.STRING)
  @JdbcTypeCode(SqlTypes.VARCHAR)
  @Column(name = "entity_type")
  private EntityType entityType;

  @Column(name = "entity_id")
  private UUID entityId;

  @Column(name = "entity_date")
  private LocalDate entityDate;

  private int revision;

  @Column(name = "applied_at")
  private Instant appliedAt;

  protected AppliedOperationEntity() {}

  AppliedOperationEntity(
      UUID operationId, UUID userId, AppliedOperation operation, int revision, Instant appliedAt) {
    this.operationId = operationId;
    this.userId = userId;
    this.entityType = operation.type();
    this.entityId = operation.entityId();
    this.entityDate = operation.entityDate();
    this.revision = revision;
    this.appliedAt = appliedAt;
  }

  AppliedOperation toOperation() {
    return new AppliedOperation(entityType, entityId, entityDate);
  }
}

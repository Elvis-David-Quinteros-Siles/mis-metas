package com.mismetas.sync.adapter.out.persistence;

import com.mismetas.shared.application.port.out.SyncLogPort;
import jakarta.persistence.EntityManager;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.stereotype.Repository;

@Repository
class JpaSyncLog implements SyncLogPort {

  private final EntityManager entities;

  JpaSyncLog(EntityManager entities) {
    this.entities = entities;
  }

  @Override
  public void lock(UUID userId) {
    entities
        .createNativeQuery("select sync_revision from users where id = :id for update")
        .setParameter("id", userId)
        .getSingleResult();
  }

  @Override
  public int currentRevision(UUID userId) {
    List<?> found =
        entities
            .createNativeQuery("select sync_revision from users where id = :id")
            .setParameter("id", userId)
            .getResultList();
    // La cuenta pudo borrarse con la sesión todavía abierta.
    return found.isEmpty() ? 0 : ((Number) found.getFirst()).intValue();
  }

  @Override
  public Optional<AppliedOperation> findApplied(UUID userId, UUID operationId) {
    return entities
        .createQuery(
            "from AppliedOperationEntity where operationId = :operation and userId = :user",
            AppliedOperationEntity.class)
        .setParameter("operation", operationId)
        .setParameter("user", userId)
        .getResultList()
        .stream()
        .findFirst()
        .map(AppliedOperationEntity::toOperation);
  }

  @Override
  public int apply(UUID userId, UUID operationId, AppliedOperation operation, Instant at) {
    var revision = nextRevision(userId);
    entities.persist(new AppliedOperationEntity(operationId, userId, operation, revision, at));
    return revision;
  }

  @Override
  public void deleteAppliedBefore(Instant limit) {
    entities
        .createQuery("delete from AppliedOperationEntity where appliedAt < :limit")
        .setParameter("limit", limit)
        .executeUpdate();
  }

  @Override
  public int nextRevision(UUID userId) {
    var revision =
        entities
            .createNativeQuery(
                """
                update users set sync_revision = sync_revision + 1
                where id = :id returning sync_revision
                """)
            .setParameter("id", userId)
            .getSingleResult();
    return ((Number) revision).intValue();
  }
}

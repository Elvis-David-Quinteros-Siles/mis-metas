package com.mismetas.auth.adapter.out.persistence;

import com.mismetas.auth.application.port.out.RefreshSessionRepositoryPort;
import com.mismetas.auth.domain.RefreshSession;
import jakarta.persistence.EntityManager;
import jakarta.persistence.LockModeType;
import java.time.Instant;
import java.util.Optional;
import java.util.UUID;
import org.springframework.stereotype.Repository;

@Repository
class JpaRefreshSessionRepository implements RefreshSessionRepositoryPort {

  private final EntityManager entities;

  JpaRefreshSessionRepository(EntityManager entities) {
    this.entities = entities;
  }

  @Override
  public Optional<RefreshSession> lockByTokenHash(String tokenHash) {
    return entities
        .createQuery(
            "from RefreshSessionEntity where tokenHash = :hash", RefreshSessionEntity.class)
        .setParameter("hash", tokenHash)
        .setLockMode(LockModeType.PESSIMISTIC_WRITE)
        .getResultStream()
        .findFirst()
        .map(RefreshSessionEntity::toDomain);
  }

  @Override
  public Optional<RefreshSession> lockById(UUID id) {
    return Optional.ofNullable(
            entities.find(RefreshSessionEntity.class, id, LockModeType.PESSIMISTIC_WRITE))
        .map(RefreshSessionEntity::toDomain);
  }

  @Override
  public void insert(RefreshSession session) {
    entities.persist(new RefreshSessionEntity(session));
  }

  @Override
  public void update(RefreshSession session) {
    entities.merge(new RefreshSessionEntity(session));
  }

  @Override
  public void revokeFamily(UUID familyId, Instant at) {
    entities
        .createQuery(
            """
            update RefreshSessionEntity set revokedAt = :at
            where familyId = :family and revokedAt is null
            """)
        .setParameter("at", at)
        .setParameter("family", familyId)
        .executeUpdate();
  }

  @Override
  public void revokeAll(UUID userId, Instant at) {
    entities
        .createQuery(
            """
            update RefreshSessionEntity set revokedAt = :at
            where userId = :user and revokedAt is null
            """)
        .setParameter("at", at)
        .setParameter("user", userId)
        .executeUpdate();
  }

  @Override
  public void deleteExpiredBefore(Instant limit) {
    entities
        .createQuery("delete from RefreshSessionEntity where expiresAt < :limit")
        .setParameter("limit", limit)
        .executeUpdate();
  }
}

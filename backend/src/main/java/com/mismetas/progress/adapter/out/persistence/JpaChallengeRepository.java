package com.mismetas.progress.adapter.out.persistence;

import com.mismetas.progress.application.port.out.ChallengeRepositoryPort;
import com.mismetas.progress.domain.Challenge;
import jakarta.persistence.EntityManager;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.stereotype.Repository;

@Repository
class JpaChallengeRepository implements ChallengeRepositoryPort {

  private final EntityManager entities;

  JpaChallengeRepository(EntityManager entities) {
    this.entities = entities;
  }

  @Override
  public Optional<Challenge> find(UUID userId, UUID id) {
    return Optional.ofNullable(entities.find(ChallengeEntity.class, id))
        .map(ChallengeEntity::toDomain)
        .filter(challenge -> challenge.userId().equals(userId));
  }

  @Override
  public Optional<Challenge> findActive(UUID userId, UUID goalId) {
    return entities
        .createQuery(
            "from ChallengeEntity where userId = :user and goalId = :goal and endedOn is null",
            ChallengeEntity.class)
        .setParameter("user", userId)
        .setParameter("goal", goalId)
        .getResultList()
        .stream()
        .findFirst()
        .map(ChallengeEntity::toDomain);
  }

  @Override
  public boolean idExists(UUID id) {
    return entities.find(ChallengeEntity.class, id) != null;
  }

  @Override
  public List<Challenge> changedSince(UUID userId, int revision, int limit) {
    return entities
        .createQuery(
            "from ChallengeEntity where userId = :user and revision > :revision order by revision",
            ChallengeEntity.class)
        .setParameter("user", userId)
        .setParameter("revision", revision)
        .setMaxResults(limit)
        .getResultList()
        .stream()
        .map(ChallengeEntity::toDomain)
        .toList();
  }

  @Override
  public void save(Challenge challenge) {
    entities.merge(new ChallengeEntity(challenge));
  }
}

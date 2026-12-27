package com.mismetas.progress.adapter.out.persistence;

import com.mismetas.progress.application.port.out.RewardRepositoryPort;
import com.mismetas.progress.domain.Reward;
import jakarta.persistence.EntityManager;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.stereotype.Repository;

@Repository
class JpaRewardRepository implements RewardRepositoryPort {

  private final EntityManager entities;

  JpaRewardRepository(EntityManager entities) {
    this.entities = entities;
  }

  @Override
  public Optional<Reward> find(UUID userId, UUID id) {
    return Optional.ofNullable(entities.find(RewardEntity.class, id))
        .map(RewardEntity::toDomain)
        .filter(reward -> reward.userId().equals(userId));
  }

  @Override
  public Optional<Reward> findSame(Reward reward) {
    return entities
        .createQuery(
            """
            from RewardEntity where userId = :user and goalId = :goal
                and (milestone = :milestone or challengeId = :challenge)
            """,
            RewardEntity.class)
        .setParameter("user", reward.userId())
        .setParameter("goal", reward.goalId())
        .setParameter("milestone", reward.milestone())
        .setParameter("challenge", reward.challengeId())
        .getResultList()
        .stream()
        .findFirst()
        .map(RewardEntity::toDomain);
  }

  @Override
  public boolean idExists(UUID id) {
    return entities.find(RewardEntity.class, id) != null;
  }

  @Override
  public List<Reward> changedSince(UUID userId, int revision, int limit) {
    return entities
        .createQuery(
            "from RewardEntity where userId = :user and revision > :revision order by revision",
            RewardEntity.class)
        .setParameter("user", userId)
        .setParameter("revision", revision)
        .setMaxResults(limit)
        .getResultList()
        .stream()
        .map(RewardEntity::toDomain)
        .toList();
  }

  @Override
  public void save(Reward reward) {
    entities.merge(new RewardEntity(reward));
  }
}

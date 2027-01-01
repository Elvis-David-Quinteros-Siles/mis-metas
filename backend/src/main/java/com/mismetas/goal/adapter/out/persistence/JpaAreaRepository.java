package com.mismetas.goal.adapter.out.persistence;

import com.mismetas.goal.application.port.out.AreaRepositoryPort;
import com.mismetas.goal.domain.Area;
import jakarta.persistence.EntityManager;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.stereotype.Repository;

@Repository
class JpaAreaRepository implements AreaRepositoryPort {

  private final EntityManager entities;

  JpaAreaRepository(EntityManager entities) {
    this.entities = entities;
  }

  @Override
  public Optional<Area> find(UUID userId, UUID id) {
    return Optional.ofNullable(entities.find(AreaEntity.class, new AreaEntity.Key(userId, id)))
        .map(AreaEntity::toDomain);
  }

  @Override
  public List<Area> changedSince(UUID userId, int revision, int limit) {
    return entities
        .createQuery(
            "from AreaEntity where userId = :user and revision > :revision order by revision",
            AreaEntity.class)
        .setParameter("user", userId)
        .setParameter("revision", revision)
        .setMaxResults(limit)
        .getResultList()
        .stream()
        .map(AreaEntity::toDomain)
        .toList();
  }

  @Override
  public void save(Area area) {
    entities.merge(new AreaEntity(area));
  }
}

package com.mismetas.sync.adapter.out.persistence;

import com.mismetas.shared.application.port.out.RevisionPort;
import jakarta.persistence.EntityManager;
import java.util.UUID;
import org.springframework.stereotype.Repository;

@Repository
class JpaRevisions implements RevisionPort {

  private final EntityManager entities;

  JpaRevisions(EntityManager entities) {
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
  public int next(UUID userId) {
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

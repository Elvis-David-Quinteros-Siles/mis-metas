package com.mismetas.media.adapter.out.persistence;

import com.mismetas.media.application.port.out.PhotoRepositoryPort;
import com.mismetas.media.domain.Photo;
import com.mismetas.shared.application.port.out.PhotoExistsPort;
import jakarta.persistence.EntityManager;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.stereotype.Repository;
import org.springframework.transaction.annotation.Transactional;

@Repository
class JpaPhotoRepository implements PhotoRepositoryPort, PhotoExistsPort {

  private final EntityManager entities;

  JpaPhotoRepository(EntityManager entities) {
    this.entities = entities;
  }

  @Override
  @Transactional
  public void insert(Photo photo) {
    entities.persist(new PhotoEntity(photo));
  }

  @Override
  public Optional<Photo> find(UUID userId, UUID id) {
    return entities
        .createQuery("from PhotoEntity where id = :id and userId = :userId", PhotoEntity.class)
        .setParameter("id", id)
        .setParameter("userId", userId)
        .getResultList()
        .stream()
        .findFirst()
        .map(PhotoEntity::toDomain);
  }

  @Override
  public boolean photoExists(UUID userId, UUID photoId) {
    return find(userId, photoId).isPresent();
  }

  @Override
  @SuppressWarnings("unchecked")
  public List<UUID> findUnused(Instant limit) {
    return entities
        .createNativeQuery(
            """
            select id from media_files m
            where user_id is null
               or (created_at <= :limit
                   and not exists (select 1 from goals g where g.photo_id = m.id))
            """,
            UUID.class)
        .setParameter("limit", limit)
        .getResultList();
  }

  @Override
  @SuppressWarnings("unchecked")
  public Optional<String> deleteIfUnused(UUID id) {
    return entities
        .createNativeQuery(
            """
            delete from media_files m
            where id = :id and not exists (select 1 from goals g where g.photo_id = m.id)
            returning storage_key
            """,
            String.class)
        .setParameter("id", id)
        .getResultList()
        .stream()
        .findFirst();
  }
}

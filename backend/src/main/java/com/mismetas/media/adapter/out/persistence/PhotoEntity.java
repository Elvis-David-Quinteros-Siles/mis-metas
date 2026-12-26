package com.mismetas.media.adapter.out.persistence;

import com.mismetas.media.domain.Photo;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "media_files")
class PhotoEntity {

  @Id private UUID id;

  @Column(name = "user_id")
  private UUID userId;

  @Column(name = "storage_key")
  private String storageKey;

  @Column(name = "mime_type")
  private String mimeType;

  @Column(name = "size_bytes")
  private int sizeBytes;

  @Column(name = "created_at")
  private Instant createdAt;

  protected PhotoEntity() {}

  PhotoEntity(Photo photo) {
    id = photo.id();
    userId = photo.userId();
    storageKey = photo.storageKey();
    mimeType = Photo.MIME_TYPE;
    sizeBytes = photo.sizeBytes();
    createdAt = photo.createdAt();
  }

  Photo toDomain() {
    return new Photo(id, userId, storageKey, sizeBytes, createdAt);
  }
}

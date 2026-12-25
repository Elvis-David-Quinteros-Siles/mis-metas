package com.mismetas.auth.adapter.out.persistence;

import com.mismetas.auth.domain.RefreshSession;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "refresh_sessions")
class RefreshSessionEntity {

  @Id private UUID id;

  @Column(name = "user_id")
  private UUID userId;

  @Column(name = "family_id")
  private UUID familyId;

  @Column(name = "token_hash")
  private String tokenHash;

  @Column(name = "expires_at")
  private Instant expiresAt;

  @Column(name = "rotated_at")
  private Instant rotatedAt;

  @Column(name = "replaced_by_id")
  private UUID replacedById;

  @Column(name = "revoked_at")
  private Instant revokedAt;

  protected RefreshSessionEntity() {}

  RefreshSessionEntity(RefreshSession session) {
    id = session.id();
    userId = session.userId();
    familyId = session.familyId();
    tokenHash = session.tokenHash();
    expiresAt = session.expiresAt();
    rotatedAt = session.rotatedAt();
    replacedById = session.replacedById();
    revokedAt = session.revokedAt();
  }

  RefreshSession toDomain() {
    return new RefreshSession(
        id, userId, familyId, tokenHash, expiresAt, rotatedAt, replacedById, revokedAt);
  }
}

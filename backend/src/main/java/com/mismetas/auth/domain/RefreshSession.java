package com.mismetas.auth.domain;

import java.time.Duration;
import java.time.Instant;
import java.util.UUID;

/** Un token de renovación emitido. Solo se conoce su hash. */
public record RefreshSession(
    UUID id,
    UUID userId,
    UUID familyId,
    String tokenHash,
    Instant expiresAt,
    Instant rotatedAt,
    UUID replacedById,
    Instant revokedAt) {

  private static final Duration LIFETIME = Duration.ofDays(30);
  private static final Duration REPEAT_TOLERANCE = Duration.ofSeconds(30);

  public static RefreshSession start(
      UUID id, UUID userId, UUID familyId, String tokenHash, Instant now) {
    return new RefreshSession(
        id, userId, familyId, tokenHash, now.plus(LIFETIME), null, null, null);
  }

  public RefreshSession next(UUID nextId, String nextTokenHash, Instant now) {
    return start(nextId, userId, familyId, nextTokenHash, now);
  }

  public RefreshSession rotatedTo(UUID nextId, Instant now) {
    // Al repetir se conserva la primera fecha: la tolerancia no se alarga.
    var since = rotatedAt == null ? now : rotatedAt;
    return new RefreshSession(id, userId, familyId, tokenHash, expiresAt, since, nextId, revokedAt);
  }

  public RefreshSession revoked(Instant now) {
    return revokedAt != null
        ? this
        : new RefreshSession(
            id, userId, familyId, tokenHash, expiresAt, rotatedAt, replacedById, now);
  }

  /**
   * @param successor la sesión que reemplazó a esta, o nulo si no hay
   */
  public RefreshDecision evaluate(RefreshSession successor, Instant now) {
    if (revokedAt != null) {
      return RefreshDecision.REVOKE_FAMILY;
    }
    if (!now.isBefore(expiresAt)) {
      return RefreshDecision.REJECT;
    }
    if (rotatedAt == null) {
      return RefreshDecision.ROTATE;
    }
    var withinTolerance = !now.isAfter(rotatedAt.plus(REPEAT_TOLERANCE));
    var successorUnused =
        successor != null && successor.rotatedAt == null && successor.revokedAt == null;
    return withinTolerance && successorUnused
        ? RefreshDecision.REPLACE_UNDELIVERED
        : RefreshDecision.REVOKE_FAMILY;
  }

  @Override
  public String toString() {
    return "RefreshSession[" + id + "]";
  }
}

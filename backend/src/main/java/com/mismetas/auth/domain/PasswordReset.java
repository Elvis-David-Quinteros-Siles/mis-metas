package com.mismetas.auth.domain;

import java.time.Duration;
import java.time.Instant;
import java.util.UUID;

/** Un código enviado por correo para cambiar la contraseña. Solo se conoce su hash (RF-24.2). */
public record PasswordReset(UUID userId, String codeHash, Instant expiresAt, int failedAttempts) {

  private static final Duration LIFETIME = Duration.ofMinutes(15);
  private static final int MAX_FAILED_ATTEMPTS = 5;

  public static PasswordReset start(UUID userId, String codeHash, Instant now) {
    return new PasswordReset(userId, codeHash, now.plus(LIFETIME), 0);
  }

  public PasswordReset failed() {
    return new PasswordReset(userId, codeHash, expiresAt, failedAttempts + 1);
  }

  public boolean isUsable(Instant now) {
    return now.isBefore(expiresAt) && failedAttempts < MAX_FAILED_ATTEMPTS;
  }

  @Override
  public String toString() {
    return "PasswordReset[" + userId + "]";
  }
}

package com.mismetas.auth.application.port.out;

import java.time.Instant;
import java.util.UUID;

public interface AccessTokenPort {

  AccessToken issue(UUID userId, Instant issuedAt);

  record AccessToken(String value, Instant expiresAt) {

    @Override
    public String toString() {
      return "AccessToken[oculto]";
    }
  }
}

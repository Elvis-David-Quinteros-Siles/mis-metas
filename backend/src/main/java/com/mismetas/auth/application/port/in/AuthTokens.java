package com.mismetas.auth.application.port.in;

import java.time.Instant;

public record AuthTokens(String accessToken, Instant accessExpiresAt, String refreshToken) {

  @Override
  public String toString() {
    return "AuthTokens[oculto]";
  }
}

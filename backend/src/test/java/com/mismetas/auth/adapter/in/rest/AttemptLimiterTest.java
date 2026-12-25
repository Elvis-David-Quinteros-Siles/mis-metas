package com.mismetas.auth.adapter.in.rest;

import static org.assertj.core.api.Assertions.assertThat;

import java.time.Duration;
import java.time.Instant;
import org.junit.jupiter.api.Test;

class AttemptLimiterTest {

  private static final Instant AHORA = Instant.parse("2026-12-25T12:00:00Z");

  private final AttemptLimiter limite = new AttemptLimiter(2, Duration.ofMinutes(15));

  @Test
  void rf01_detieneAlSuperarElMaximoSinAfectarAOtros() {
    assertThat(limite.tryAcquire("a", AHORA)).isTrue();
    assertThat(limite.tryAcquire("a", AHORA)).isTrue();
    assertThat(limite.tryAcquire("a", AHORA)).isFalse();
    assertThat(limite.tryAcquire("b", AHORA)).isTrue();
  }

  @Test
  void rf01_permiteDeNuevoAlTerminarLaVentana() {
    limite.tryAcquire("a", AHORA);
    limite.tryAcquire("a", AHORA);
    assertThat(limite.tryAcquire("a", AHORA.plus(Duration.ofMinutes(15)).minusMillis(1))).isFalse();
    assertThat(limite.tryAcquire("a", AHORA.plus(Duration.ofMinutes(15)))).isTrue();
  }
}

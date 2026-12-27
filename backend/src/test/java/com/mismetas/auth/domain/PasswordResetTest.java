package com.mismetas.auth.domain;

import static org.assertj.core.api.Assertions.assertThat;

import java.time.Duration;
import java.time.Instant;
import java.util.UUID;
import org.junit.jupiter.api.Test;

class PasswordResetTest {

  private static final Instant AHORA = Instant.parse("2026-12-27T12:00:00Z");

  private final PasswordReset pedido = PasswordReset.start(new UUID(0, 1), "hash", AHORA);

  @Test
  void rf24_2_elCodigoVenceALos15Minutos() {
    assertThat(pedido.isUsable(AHORA.plus(Duration.ofMinutes(15)).minusMillis(1))).isTrue();
    assertThat(pedido.isUsable(AHORA.plus(Duration.ofMinutes(15)))).isFalse();
  }

  @Test
  void rf24_2_elQuintoFalloLoAnula() {
    var cuarto = pedido.failed().failed().failed().failed();
    assertThat(cuarto.isUsable(AHORA)).isTrue();
    assertThat(cuarto.failed().isUsable(AHORA)).isFalse();
  }

  @Test
  void rnf12_noSeEscribeElHash() {
    assertThat(pedido.toString()).doesNotContain("hash");
  }
}

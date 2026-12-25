package com.mismetas.shared.adapter.out.id;

import static org.assertj.core.api.Assertions.assertThat;

import java.time.Instant;
import java.util.stream.IntStream;
import org.junit.jupiter.api.Test;

class UuidV7GeneratorTest {

  private static final Instant AHORA = Instant.parse("2026-12-25T12:00:00.123Z");

  private final UuidV7Generator generador = new UuidV7Generator(() -> AHORA);

  @Test
  void t011_esUnUuidVersion7ConLaHora() {
    var id = generador.newId();
    assertThat(id.version()).isEqualTo(7);
    assertThat(id.variant()).isEqualTo(2);
    assertThat(id.getMostSignificantBits() >>> 16).isEqualTo(AHORA.toEpochMilli());
  }

  @Test
  void t011_noSeRepiteEnElMismoMilisegundo() {
    assertThat(IntStream.range(0, 1000).mapToObj(i -> generador.newId()).distinct()).hasSize(1000);
  }
}

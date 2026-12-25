package com.mismetas.auth.domain;

import static org.assertj.core.api.Assertions.assertThat;

import java.time.Duration;
import java.time.Instant;
import java.util.UUID;
import org.junit.jupiter.api.Test;

class RefreshSessionTest {

  private static final Instant INICIO = Instant.parse("2026-12-25T12:00:00Z");
  private static final UUID USUARIO = new UUID(0, 1);
  private static final UUID FAMILIA = new UUID(0, 2);

  private final RefreshSession primera = nueva(10);
  private final RefreshSession segunda = nueva(11);

  @Test
  void rf01_3_unaSesionVigenteSeRenueva() {
    assertThat(primera.evaluate(null, INICIO.plusSeconds(60))).isEqualTo(RefreshDecision.ROTATE);
  }

  @Test
  void rf01_4_venceALos30Dias() {
    var fin = INICIO.plus(Duration.ofDays(30));
    assertThat(primera.evaluate(null, fin.minusMillis(1))).isEqualTo(RefreshDecision.ROTATE);
    assertThat(primera.evaluate(null, fin)).isEqualTo(RefreshDecision.REJECT);
  }

  @Test
  void rf01_7_repetirElAnteriorSeToleraHasta30Segundos() {
    var rotada = primera.rotatedTo(segunda.id(), INICIO);
    assertThat(rotada.evaluate(segunda, INICIO.plusSeconds(30)))
        .isEqualTo(RefreshDecision.REPLACE_UNDELIVERED);
    assertThat(rotada.evaluate(segunda, INICIO.plusSeconds(30).plusMillis(1)))
        .isEqualTo(RefreshDecision.REVOKE_FAMILY);
  }

  @Test
  void rf01_7_noSeToleraSiElSiguienteYaSeUso() {
    var rotada = primera.rotatedTo(segunda.id(), INICIO);
    var usada = segunda.rotatedTo(new UUID(0, 12), INICIO.plusSeconds(5));
    assertThat(rotada.evaluate(usada, INICIO.plusSeconds(10)))
        .isEqualTo(RefreshDecision.REVOKE_FAMILY);
  }

  @Test
  void rf01_7_noSeToleraSiElSiguienteFueRevocadoONoExiste() {
    var rotada = primera.rotatedTo(segunda.id(), INICIO);
    assertThat(rotada.evaluate(segunda.revoked(INICIO), INICIO.plusSeconds(10)))
        .isEqualTo(RefreshDecision.REVOKE_FAMILY);
    assertThat(rotada.evaluate(null, INICIO.plusSeconds(10)))
        .isEqualTo(RefreshDecision.REVOKE_FAMILY);
  }

  @Test
  void rf01_7_repetirVariasVecesNoAlargaLaTolerancia() {
    var rotada =
        primera.rotatedTo(segunda.id(), INICIO).rotatedTo(new UUID(0, 12), INICIO.plusSeconds(20));
    assertThat(rotada.rotatedAt()).isEqualTo(INICIO);
    assertThat(rotada.replacedById()).isEqualTo(new UUID(0, 12));
  }

  @Test
  void rf01_5_unaSesionRevocadaNoSeRenueva() {
    assertThat(primera.revoked(INICIO).evaluate(null, INICIO.plusSeconds(1)))
        .isEqualTo(RefreshDecision.REVOKE_FAMILY);
  }

  @Test
  void rf01_5_revocarDosVecesConservaLaPrimeraFecha() {
    var revocada = primera.revoked(INICIO).revoked(INICIO.plusSeconds(60));
    assertThat(revocada.revokedAt()).isEqualTo(INICIO);
  }

  @Test
  void rf01_3_laRotacionConservaLaFamiliaYReiniciaLaVigencia() {
    var siguiente = primera.next(new UUID(0, 20), "hash-20", INICIO.plus(Duration.ofDays(5)));
    assertThat(siguiente.familyId()).isEqualTo(FAMILIA);
    assertThat(siguiente.userId()).isEqualTo(USUARIO);
    assertThat(siguiente.expiresAt()).isEqualTo(INICIO.plus(Duration.ofDays(35)));
  }

  private static RefreshSession nueva(long id) {
    return RefreshSession.start(new UUID(0, id), USUARIO, FAMILIA, "hash-" + id, INICIO);
  }
}

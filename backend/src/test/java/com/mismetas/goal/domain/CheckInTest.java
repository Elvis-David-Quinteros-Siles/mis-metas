package com.mismetas.goal.domain;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import java.time.DayOfWeek;
import java.time.LocalDate;
import java.util.Set;
import java.util.UUID;
import org.junit.jupiter.api.Test;

class CheckInTest {

  private static final LocalDate CREADA = LocalDate.parse("2026-12-07");
  private static final LocalDate LIMITE = LocalDate.parse("2026-12-26");

  private final Goal meta =
      Goal.create(
          new UUID(0, 1),
          new UUID(0, 2),
          new GoalDetails("Leer", DayPart.ANYTIME, null, null, null, null),
          Rhythm.on(Set.of(DayOfWeek.MONDAY)),
          CREADA,
          LIMITE);

  @Test
  void rf04_5_noSeMarcanDiasFuturosNiAnterioresALaCreacion() {
    assertThat(registrar(CREADA).localDate()).isEqualTo(CREADA);
    assertThat(registrar(LIMITE).localDate()).isEqualTo(LIMITE);
    esInvalida(CREADA.minusDays(1));
    esInvalida(LIMITE.plusDays(1));
    esInvalida(null);
  }

  @Test
  void rf05_2_laVersionMinimaCuentaComoCumplida() {
    assertThat(CheckInStatus.DONE.isFulfilled()).isTrue();
    assertThat(CheckInStatus.MINIMAL.isFulfilled()).isTrue();
    assertThat(CheckInStatus.NONE.isFulfilled()).isFalse();
  }

  @Test
  void s13_otroRegistroDelMismoDiaConservaElPrimerId() {
    var cambiado =
        registrar(CREADA).marked(new Mark(CheckInStatus.NONE, false, null, null, null), null);
    assertThat(cambiado.id()).isEqualTo(new UUID(0, 9));
    assertThat(cambiado.status()).isEqualTo(CheckInStatus.NONE);
  }

  @Test
  void rf03_2_unDiaSinProgramarTambienSePuedeRegistrar() {
    assertThat(registrar(CREADA.plusDays(1)).status()).isEqualTo(CheckInStatus.DONE);
  }

  private CheckIn registrar(LocalDate fecha) {
    return CheckIn.empty(new UUID(0, 9), meta, fecha, LIMITE)
        .marked(new Mark(CheckInStatus.DONE, false, null, null, null), null);
  }

  private void esInvalida(LocalDate fecha) {
    assertThatThrownBy(() -> registrar(fecha))
        .isInstanceOfSatisfying(
            InvalidGoalException.class, e -> assertThat(e.field()).isEqualTo("localDate"));
  }
}

package com.mismetas.goal.domain;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import java.time.DayOfWeek;
import java.time.LocalDate;
import java.util.Set;
import java.util.UUID;
import org.assertj.core.api.ThrowableAssert.ThrowingCallable;
import org.junit.jupiter.api.Test;

/** RF-20 y RF-21: cantidad o duración de una meta, y lo sumado en un día. */
class AmountTest {

  private static final LocalDate CREADA = LocalDate.parse("2026-12-07");

  @Test
  void rf20_1_laCantidadVaDe2A999() {
    assertThat(new Measure(2, null, null).target()).isEqualTo(2);
    assertThat(new Measure(999, null, null).target()).isEqualTo(999);
    esInvalido("target", () -> new Measure(1, null, null));
    esInvalido("target", () -> new Measure(1000, null, null));
  }

  @Test
  void rf20_1_laUnidadTieneHasta20CaracteresYVaConLaCantidad() {
    assertThat(new Measure(8, " vasos ", null).unit()).isEqualTo("vasos");
    assertThat(new Measure(8, "💧".repeat(20), null).unit()).hasSize(40);
    esInvalido("unit", () -> new Measure(8, "a".repeat(21), null));
    assertThat(new Measure(null, "vasos", null)).isEqualTo(Measure.NONE);
  }

  @Test
  void rf21_1_laDuracionVaDe1A180Minutos() {
    assertThat(new Measure(null, null, 1).durationMinutes()).isEqualTo(1);
    assertThat(new Measure(null, null, 180).durationMinutes()).isEqualTo(180);
    esInvalido("durationMinutes", () -> new Measure(null, null, 0));
    esInvalido("durationMinutes", () -> new Measure(null, null, 181));
  }

  @Test
  void s67_unaMetaNoTieneCantidadYDuracionALaVez() {
    esInvalido("durationMinutes", () -> new Measure(8, "vasos", 20));
  }

  @Test
  void rf20_2_alLlegarALaCantidadQuedaCumplida() {
    var cinco = vacio().adding(5, null, 8);
    assertThat(cinco.status()).isEqualTo(CheckInStatus.NONE);
    assertThat(cinco.amount()).isEqualTo(5);
    assertThat(cinco.target()).isEqualTo(8);
    assertThat(cinco.adding(3, null, 8).status()).isEqualTo(CheckInStatus.DONE);
  }

  @Test
  void rf20_4_alRestarVuelveAEmpezada() {
    var resta = vacio().adding(8, null, 8).adding(-1, null, 8);
    assertThat(resta.status()).isEqualTo(CheckInStatus.NONE);
    assertThat(resta.amount()).isEqualTo(7);
  }

  @Test
  void rf20_3_elTotalQuedaEntre0Y999() {
    assertThat(vacio().adding(2, null, 8).adding(-5, null, 8).amount()).isZero();
    assertThat(vacio().adding(999, null, 8).adding(5, null, 8).amount()).isEqualTo(999);
    esInvalido("delta", () -> vacio().adding(0, null, 8));
    esInvalido("delta", () -> vacio().adding(1000, null, 8));
    esInvalido("delta", () -> vacio().adding(-1000, null, 8));
  }

  @Test
  void rf20_sumarEnUnaMetaSinCantidadNoSePuede() {
    esInvalido("goalId", () -> vacio().adding(1, null, null));
  }

  @Test
  void rnf10_completarDeUnaVezDejaLaCantidadDelDiaYDesmarcarLaVacia() {
    var completa =
        vacio().adding(3, null, 8).marked(new Mark(CheckInStatus.DONE, false, null, null, null), 8);
    assertThat(completa.amount()).isEqualTo(8);
    assertThat(
            vacio()
                .adding(9, null, 8)
                .marked(new Mark(CheckInStatus.DONE, false, null, null, null), 8)
                .amount())
        .isEqualTo(9);
    assertThat(completa.marked(new Mark(CheckInStatus.NONE, false, null, null, null), 8).amount())
        .isZero();
  }

  @Test
  void s68_laVersionMinimaConservaLoSumadoYPasaACompletaAlLlegar() {
    var minima =
        vacio()
            .adding(3, null, 8)
            .marked(new Mark(CheckInStatus.MINIMAL, false, null, null, null), 8);
    assertThat(minima.amount()).isEqualTo(3);
    assertThat(minima.adding(1, null, 8).status()).isEqualTo(CheckInStatus.MINIMAL);
    assertThat(minima.adding(5, null, 8).status()).isEqualTo(CheckInStatus.DONE);
  }

  @Test
  void s95_noPuedoConservaLoSumadoYSumarLoQuita() {
    var omitida =
        vacio().adding(3, null, 8).marked(new Mark(CheckInStatus.NONE, true, null, null, null), 8);
    assertThat(omitida.amount()).isEqualTo(3);
    assertThat(omitida.marked(new Mark(CheckInStatus.NONE, false, null, null, null), 8).amount())
        .isEqualTo(3);
    var sumada = omitida.adding(1, null, 8);
    assertThat(sumada.skipped()).isFalse();
    assertThat(sumada.amount()).isEqualTo(4);
  }

  private static CheckIn vacio() {
    var meta =
        Goal.create(
            new UUID(0, 1),
            new UUID(0, 2),
            new GoalDetails("Agua", DayPart.ANYTIME, null, null, null, null),
            Rhythm.on(Set.of(DayOfWeek.MONDAY)),
            CREADA,
            CREADA);
    return CheckIn.empty(new UUID(0, 9), meta, CREADA, CREADA);
  }

  private static void esInvalido(String campo, ThrowingCallable accion) {
    assertThatThrownBy(accion)
        .isInstanceOfSatisfying(
            InvalidGoalException.class, e -> assertThat(e.field()).isEqualTo(campo));
  }
}

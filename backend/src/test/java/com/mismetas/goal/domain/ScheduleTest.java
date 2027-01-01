package com.mismetas.goal.domain;

import static java.time.DayOfWeek.FRIDAY;
import static java.time.DayOfWeek.MONDAY;
import static java.time.DayOfWeek.SUNDAY;
import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import java.time.DayOfWeek;
import java.time.LocalDate;
import java.util.EnumSet;
import java.util.Set;
import org.junit.jupiter.api.Test;

class ScheduleTest {

  private static final LocalDate FECHA = LocalDate.parse("2026-12-21");

  @Test
  void rf03_2_elLunesEsElPrimerBitYElDomingoElUltimo() {
    assertThat(new Schedule(FECHA, Set.of(MONDAY)).daysMask()).isEqualTo(1);
    assertThat(new Schedule(FECHA, Set.of(SUNDAY)).daysMask()).isEqualTo(64);
    assertThat(new Schedule(FECHA, EnumSet.allOf(DayOfWeek.class)).daysMask()).isEqualTo(127);
    assertThat(new Schedule(FECHA, Set.of()).daysMask()).isZero();
  }

  @Test
  void rf03_2_laMascaraSeConvierteEnLosMismosDias() {
    for (int mask = 0; mask <= 127; mask++) {
      assertThat(Schedule.ofMask(FECHA, mask, null).daysMask()).isEqualTo(mask);
    }
    assertThat(Schedule.ofMask(FECHA, 17, null).days()).containsExactly(MONDAY, FRIDAY);
  }

  @Test
  void rf03_2_rechazaMascarasImposibles() {
    assertThatThrownBy(() -> Schedule.ofMask(FECHA, 128, null))
        .isInstanceOf(IllegalArgumentException.class);
    assertThatThrownBy(() -> Schedule.ofMask(FECHA, -1, null))
        .isInstanceOf(IllegalArgumentException.class);
  }
}

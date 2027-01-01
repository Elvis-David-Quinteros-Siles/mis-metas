package com.mismetas.planner.domain;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.mismetas.goal.domain.InvalidGoalException;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;
import org.junit.jupiter.api.Test;

class PlannedTest {

  private static final UUID ID = UUID.randomUUID();
  private static final LocalDate DIA = LocalDate.parse("2026-01-05");

  @Test
  void rnf15_ningunoSeEscribeConSusTextos() {
    var todos =
        List.of(
            new Project(ID, ID, "Zanahoria", "Zanahoria", null, null, null, false, 0),
            new ProjectStep(ID, ID, ID, "Zanahoria", 1, null, null, false, 0),
            new Task(ID, ID, "Zanahoria", null, null, false, 0),
            new SpecialDate(ID, ID, "Zanahoria", DIA, true, null, false, 0));
    assertThat(todos.toString()).doesNotContain("Zanahoria");
  }

  @Test
  void rf30_quitarVaciaLosTextos() {
    var meta = new Project(ID, ID, "Mudarme", "Más luz", null, DIA, null, true, 3);
    assertThat(meta.name()).isEmpty();
    assertThat(meta.why()).isNull();
    var paso = new ProjectStep(ID, ID, ID, "Embalar", 7, DIA, null, false, 3).withoutText();
    assertThat(paso.text()).isEmpty();
    assertThat(paso.removed()).isTrue();
    assertThat(paso.position()).isEqualTo(7);
    assertThat(paso.withRevision(9).revision()).isEqualTo(9);
  }

  @Test
  void rf31_unaFechaEspecialNecesitaDia() {
    assertThatThrownBy(() -> new SpecialDate(ID, ID, "Mamá", null, true, null, false, 0))
        .isInstanceOf(InvalidGoalException.class);
    assertThatThrownBy(() -> new DayFocus(ID, null, List.of(), 0))
        .isInstanceOf(InvalidGoalException.class);
    assertThat(new DayFocus(ID, DIA, List.of(ID), 0).withRevision(4).itemIds()).containsExactly(ID);
  }
}

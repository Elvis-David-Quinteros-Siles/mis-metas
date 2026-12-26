package com.mismetas.ai.domain;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.mismetas.ai.domain.CoachAnswer.Proposals;
import com.mismetas.goal.domain.DayPart;
import com.mismetas.goal.domain.InvalidGoalException;
import java.time.DayOfWeek;
import java.util.Collections;
import java.util.List;
import java.util.Set;
import org.junit.jupiter.api.Test;

class CoachTest {

  private static final GoalSuggestion LEER =
      GoalSuggestion.improved("Leer 10 páginas", "Al acostarme", "Leer 1 página");

  @Test
  void rf09_1_elDeseoSeLimpiaYEsObligatorio() {
    assertThat(new Wish("  Aprender inglés ", " ", null).text()).isEqualTo("Aprender inglés");
    assertThat(new Wish("Aprender", " ", null).why()).isNull();
    assertThat(new Wish("Aprender", null, null).availableAt()).isEqualTo(DayPart.ANYTIME);
    assertInvalid("wish", () -> new Wish(" ", null, null));
    assertInvalid("wish", () -> new Wish(null, null, null));
  }

  @Test
  void s08_limitesDeTexto() {
    assertThat(new Wish("a".repeat(300), "b".repeat(300), null).why()).hasSize(300);
    assertInvalid("wish", () -> new Wish("a".repeat(301), null, null));
    assertInvalid("why", () -> new Wish("a", "b".repeat(301), null));
    assertThat(new RoughGoal("a".repeat(120), null).text()).hasSize(120);
    assertInvalid("text", () -> new RoughGoal("a".repeat(121), null));
    assertInvalid("text", () -> new RoughGoal(null, null));
    assertInvalid("why", () -> new RoughGoal("a", "b".repeat(301)));
  }

  @Test
  void rf09_1_sonDeUnaATresPropuestas() {
    assertThat(new Proposals(Collections.nCopies(3, LEER)).suggestions()).hasSize(3);
    assertThatThrownBy(() -> new Proposals(List.of())).isInstanceOf(InvalidGoalException.class);
    assertThatThrownBy(() -> new Proposals(Collections.nCopies(4, LEER)))
        .isInstanceOf(InvalidGoalException.class);
  }

  @Test
  void rf09_2_unaPropuestaIncompletaNoVale() {
    var lunes = Set.of(DayOfWeek.MONDAY);
    assertInvalid("days", () -> propuesta("a", Set.of(), DayPart.NIGHT, "b", "c"));
    assertInvalid("days", () -> propuesta("a", null, DayPart.NIGHT, "b", "c"));
    assertInvalid("dayPart", () -> propuesta("a", lunes, null, "b", "c"));
    assertInvalid("cue", () -> propuesta("a", lunes, DayPart.NIGHT, " ", "c"));
    assertInvalid("minimalVersion", () -> propuesta("a", lunes, DayPart.NIGHT, "b", null));
    assertInvalid("text", () -> propuesta("a".repeat(121), lunes, DayPart.NIGHT, "b", "c"));
  }

  @Test
  void rnf05_nadaDeLoEscritoSaleEnUnRegistro() {
    assertThat(new Wish("Secreto", "Secreto", null) + "" + new RoughGoal("Secreto", null) + LEER)
        .doesNotContain("Secreto", "Leer");
  }

  private static GoalSuggestion propuesta(
      String text, Set<DayOfWeek> days, DayPart dayPart, String cue, String minimalVersion) {
    return new GoalSuggestion(text, days, dayPart, cue, minimalVersion);
  }

  private static void assertInvalid(String field, Runnable action) {
    assertThatThrownBy(action::run)
        .isInstanceOfSatisfying(
            InvalidGoalException.class, e -> assertThat(e.field()).isEqualTo(field));
  }
}

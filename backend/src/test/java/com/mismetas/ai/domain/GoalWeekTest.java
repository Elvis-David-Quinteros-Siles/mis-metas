package com.mismetas.ai.domain;

import static org.assertj.core.api.Assertions.assertThat;

import com.mismetas.goal.domain.CheckIn;
import com.mismetas.goal.domain.CheckInStatus;
import com.mismetas.goal.domain.DayPart;
import com.mismetas.goal.domain.Goal;
import com.mismetas.goal.domain.GoalDetails;
import com.mismetas.goal.domain.Measure;
import com.mismetas.goal.domain.Rhythm;
import com.mismetas.goal.domain.SkipReason;
import java.time.DayOfWeek;
import java.time.LocalDate;
import java.util.EnumSet;
import java.util.List;
import java.util.Set;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import tools.jackson.databind.json.JsonMapper;

class GoalWeekTest {

  private static final UUID ANA = UUID.randomUUID();
  private static final LocalDate DOMINGO = LocalDate.parse("2026-12-27");
  private static final LocalDate LUNES = DOMINGO.minusDays(6);
  private static final Set<DayOfWeek> TODOS = EnumSet.allOf(DayOfWeek.class);

  private final Goal leer = meta("Leer", TODOS, "Una página", new Measure(null, null, 20), true);
  private final Goal correr =
      meta("Correr", EnumSet.of(DayOfWeek.MONDAY, DayOfWeek.SUNDAY), null, Measure.NONE, false);

  @Test
  void p25_loQueSaleNoLlevaPorqueFotoCorreoNiIds() {
    var semana = semana(List.of(leer), List.of(), Set.of());
    for (var contexto : List.of(semana.conversation(), semana.day())) {
      var enviado = new JsonMapper().writeValueAsString(contexto);
      assertThat(enviado)
          .contains("Leer")
          .doesNotContain("Secreto", "Al cenar", "Una página", ANA.toString(), leer.id().toString())
          .doesNotContain(leer.details().photoId().toString());
    }
  }

  @Test
  void p29_losDatosParaOrdenarSoloVanAlOrdenar() {
    var semana = semana(List.of(leer), List.of(), Set.of());
    assertThat(semana.conversation().goals().getFirst().dayPart()).isEqualTo(DayPart.NIGHT);
    assertThat(semana.conversation().goals().getFirst().traits()).isNull();
    assertThat(semana.day().goals().getFirst().traits())
        .isEqualTo(new CompanionGoal.Traits(20, true, true));
  }

  @Test
  void rf23_5_cuentaLoCumplidoDeLosUltimosSieteDias() {
    var registros =
        List.of(
            registro(leer, LUNES, CheckInStatus.DONE, false),
            registro(leer, LUNES.plusDays(1), CheckInStatus.MINIMAL, false),
            registro(leer, LUNES.plusDays(2), CheckInStatus.NONE, false),
            // Ni «Hoy no puedo» ni un descanso son días fallados.
            registro(leer, LUNES.plusDays(3), CheckInStatus.NONE, true));
    var meta =
        semana(List.of(leer), registros, Set.of(LUNES.plusDays(4)))
            .conversation()
            .goals()
            .getFirst();
    assertThat(meta.fulfilled()).isEqualTo(2);
    // Hoy falta marcarla: todavía no cuenta.
    assertThat(meta.scheduled()).isEqualTo(4);
  }

  @Test
  void rf23_5_loCumplidoEnUnDescansoCuenta() {
    var registros = List.of(registro(leer, DOMINGO, CheckInStatus.DONE, false));
    var meta = semana(List.of(leer), registros, Set.of(DOMINGO)).conversation().goals().getFirst();
    assertThat(meta.fulfilled()).isEqualTo(1);
    assertThat(meta.scheduled()).isEqualTo(7);
  }

  @Test
  void s121_lasMetasEnPausaNoSeEnvian() {
    var enPausa = leer.paused(DOMINGO, null, DOMINGO);
    var semana = semana(List.of(enPausa, correr), List.of(), Set.of());
    assertThat(semana.goals()).containsExactly(correr);
    assertThat(semana.conversation().goals()).hasSize(1);
  }

  @Test
  void s121_deUnaSemanalSoloVaLoCumplido() {
    var nadar = conRitmo(new Rhythm(TODOS, 2), false);
    var una = List.of(registro(nadar, LUNES, CheckInStatus.DONE, false));
    var semana = semana(List.of(nadar), una, Set.of());
    var enviada = semana.conversation().goals().getFirst();
    assertThat(enviada.fulfilled()).isEqualTo(1);
    assertThat(enviada.scheduled()).isEqualTo(1);
    assertThat(semana.due()).containsExactly(nadar);
    var dos =
        List.of(una.getFirst(), registro(nadar, LUNES.plusDays(2), CheckInStatus.MINIMAL, false));
    assertThat(semana(List.of(nadar), dos, Set.of()).due()).isEmpty();
    // El lunes empieza otra semana, aunque lo cumplido siga en los últimos 7 días.
    var lunes = new GoalWeek(List.of(nadar), dos, Set.of(), DOMINGO.plusDays(1));
    assertThat(lunes.due()).containsExactly(nadar);
  }

  @Test
  void s121_unHabitoParaDejarNoSeOrdenaNiFalla() {
    var dejar = conRitmo(Rhythm.on(TODOS), true);
    var registros = List.of(registro(dejar, LUNES, CheckInStatus.DONE, false));
    var semana = semana(List.of(dejar), registros, Set.of());
    assertThat(semana.due()).isEmpty();
    var enviada = semana.conversation().goals().getFirst();
    assertThat(enviada.fulfilled()).isEqualTo(1);
    assertThat(enviada.scheduled()).isEqualTo(1);
  }

  @Test
  void s85_loAnteriorAEmpezarDeNuevoNoSeRecuerda() {
    var nueva = leer.restarted(DOMINGO.minusDays(1), DOMINGO);
    var meta = semana(List.of(nueva), List.of(), Set.of()).conversation().goals().getFirst();
    assertThat(meta.scheduled()).isEqualTo(1);
  }

  @Test
  void rf23_6_paraHoySoloVanLasQueTocanYFaltan() {
    assertThat(semana(List.of(leer, correr), List.of(), Set.of()).due())
        .containsExactly(leer, correr);
    var hecha = List.of(registro(leer, DOMINGO, CheckInStatus.DONE, false));
    assertThat(semana(List.of(leer, correr), hecha, Set.of()).due()).containsExactly(correr);
    var noPuedo = List.of(registro(correr, DOMINGO, CheckInStatus.NONE, true));
    assertThat(semana(List.of(leer, correr), noPuedo, Set.of()).due()).containsExactly(leer);
    assertThat(semana(List.of(leer), List.of(), Set.of(DOMINGO)).due()).isEmpty();
    var martes = new GoalWeek(List.of(correr), List.of(), Set.of(), LUNES.plusDays(1));
    assertThat(martes.due()).isEmpty();
  }

  private static GoalWeek semana(List<Goal> metas, List<CheckIn> registros, Set<LocalDate> libres) {
    return new GoalWeek(metas, registros, libres, DOMINGO);
  }

  private static Goal meta(
      String texto, Set<DayOfWeek> dias, String minima, Measure medida, boolean importante) {
    var detalles =
        new GoalDetails(
            texto,
            DayPart.NIGHT,
            "Al cenar",
            "Secreto",
            minima,
            UUID.randomUUID(),
            medida,
            importante,
            null,
            false,
            null);
    return Goal.create(
        UUID.randomUUID(), ANA, detalles, Rhythm.on(dias), LUNES.minusDays(30), DOMINGO);
  }

  @Test
  void p37_elMotivoYLaHoraNoLleganALaIa() {
    var id = UUID.randomUUID();
    var conTodo =
        List.of(
            new CheckIn(
                id,
                leer.id(),
                ANA,
                LUNES,
                CheckInStatus.NONE,
                true,
                SkipReason.OTHER,
                "Zanahoria",
                null,
                0,
                null,
                1),
            new CheckIn(
                id,
                leer.id(),
                ANA,
                DOMINGO.minusDays(1),
                CheckInStatus.DONE,
                false,
                null,
                null,
                7,
                0,
                null,
                2));
    var sinNada =
        List.of(
            registro(leer, LUNES, CheckInStatus.NONE, true),
            registro(leer, DOMINGO.minusDays(1), CheckInStatus.DONE, false));
    var metas = List.of(leer);
    assertThat(semana(metas, conTodo, Set.of()).conversation())
        .isEqualTo(semana(metas, sinNada, Set.of()).conversation());
    assertThat(semana(metas, conTodo, Set.of()).day())
        .isEqualTo(semana(metas, sinNada, Set.of()).day());
  }

  private static Goal conRitmo(Rhythm ritmo, boolean dejar) {
    var detalles =
        new GoalDetails(
            "Nadar", DayPart.NIGHT, null, null, null, null, Measure.NONE, false, null, dejar, null);
    return Goal.create(UUID.randomUUID(), ANA, detalles, ritmo, LUNES.minusDays(30), DOMINGO);
  }

  private static CheckIn registro(Goal meta, LocalDate dia, CheckInStatus estado, boolean noPuedo) {
    return new CheckIn(
        UUID.randomUUID(), meta.id(), ANA, dia, estado, noPuedo, null, null, null, 0, null, 1);
  }
}

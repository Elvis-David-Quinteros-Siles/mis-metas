package com.mismetas.goal.domain;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import java.time.DayOfWeek;
import java.time.Instant;
import java.time.LocalDate;
import java.util.EnumSet;
import java.util.Set;
import java.util.UUID;
import org.assertj.core.api.ThrowableAssert.ThrowingCallable;
import org.junit.jupiter.api.Test;

/** RF-27 a RF-29: veces por semana, hábitos para dejar y subir poco a poco. */
class RhythmTest {

  private static final Set<DayOfWeek> TODOS = EnumSet.allOf(DayOfWeek.class);
  private static final LocalDate MIERCOLES = LocalDate.parse("2026-12-23");
  private static final LocalDate LUNES = LocalDate.parse("2026-12-28");
  private static final LocalDate LIMITE = MIERCOLES.plusDays(1);
  private static final Rhythm TRES_VECES = new Rhythm(TODOS, 3);
  private static final Rhythm FIJOS = Rhythm.on(Set.of(DayOfWeek.MONDAY));

  @Test
  void rf27_1_pideDe1A6VecesConLosSieteDias() {
    esInvalido("weeklyTimes", () -> new Rhythm(TODOS, 0));
    esInvalido("weeklyTimes", () -> new Rhythm(TODOS, 7));
    esInvalido("weeklyTimes", () -> new Rhythm(Set.of(DayOfWeek.MONDAY), 3));
    esInvalido("days", () -> new Rhythm(Set.of(), null));
    assertThat(new Rhythm(TODOS, 6).isWeekly()).isTrue();
  }

  @Test
  void rf27_7_elCambioPuedeEmpezarElLunesSiguiente() {
    var semanal = crear(FIJOS).reschedule(TRES_VECES, LUNES, MIERCOLES, LIMITE);
    assertThat(semanal.schedules()).hasSize(2);
    assertThat(semanal.schedules().getLast()).isEqualTo(new Schedule(LUNES, TODOS, 3));
    var deVuelta = crear(TRES_VECES).reschedule(FIJOS, LUNES, MIERCOLES, LIMITE);
    assertThat(deVuelta.schedules().getLast().weeklyTimes()).isNull();
    // Entre días fijos no hace falta esperar, y más de una semana no tiene sentido.
    esInvalido("effectiveFrom", () -> crear(FIJOS).reschedule(FIJOS, LUNES, MIERCOLES, LIMITE));
    esInvalido(
        "effectiveFrom",
        () -> crear(FIJOS).reschedule(TRES_VECES, LIMITE.plusDays(8), MIERCOLES, LIMITE));
  }

  @Test
  void s126_pausarConservaElRitmoElegido() {
    var prevista = crear(FIJOS).reschedule(TRES_VECES, LUNES, MIERCOLES, LIMITE);
    var enPausa = prevista.paused(MIERCOLES, LUNES, LIMITE);
    assertThat(enPausa.schedules().getLast()).isEqualTo(new Schedule(LUNES.plusDays(1), TODOS, 3));
  }

  @Test
  void rf08_2_alRecuperarlaSigueSiendoSemanal() {
    var recuperada =
        crear(TRES_VECES)
            .deleted(Instant.parse("2026-12-20T12:00:00Z"))
            .restored(LocalDate.parse("2026-12-20"), false, MIERCOLES);
    assertThat(recuperada.schedules().getLast()).isEqualTo(new Schedule(MIERCOLES, TODOS, 3));
  }

  @Test
  void rf28_4_paraDejarNoAdmiteCantidadDuracionNiVersionMinima() {
    assertThat(detalles(Measure.NONE, null, true, null).quitting()).isTrue();
    esInvalido("quitting", () -> detalles(new Measure(8, null, null), null, true, null));
    esInvalido("quitting", () -> detalles(new Measure(null, null, 10), null, true, null));
    esInvalido("quitting", () -> detalles(Measure.NONE, "Una menos", true, null));
  }

  @Test
  void rf29_1_laSubidaLlegaMasAltoQueElValorActual() {
    var diez = new Measure(null, null, 10);
    assertThat(detalles(diez, null, false, subida(30, 5)).ramp().to()).isEqualTo(30);
    esInvalido("ramp", () -> detalles(diez, null, false, subida(10, 5)));
    esInvalido("ramp", () -> detalles(diez, null, false, subida(181, 5)));
    esInvalido("ramp", () -> detalles(Measure.NONE, null, false, subida(30, 5)));
    esInvalido("ramp", () -> subida(30, 0));
    esInvalido("ramp", () -> new Ramp(30, 5, null));
  }

  private static Ramp subida(int hasta, int de) {
    return new Ramp(hasta, de, MIERCOLES);
  }

  private static GoalDetails detalles(Measure medida, String minima, boolean dejar, Ramp subida) {
    return new GoalDetails(
        "Correr", DayPart.ANYTIME, null, null, minima, null, medida, false, null, dejar, subida);
  }

  private static Goal crear(Rhythm ritmo) {
    return Goal.create(
        new UUID(0, 1),
        new UUID(0, 2),
        detalles(Measure.NONE, null, false, null),
        ritmo,
        LocalDate.parse("2026-12-07"),
        LIMITE);
  }

  private static void esInvalido(String campo, ThrowingCallable accion) {
    assertThatThrownBy(accion)
        .isInstanceOfSatisfying(
            InvalidGoalException.class, e -> assertThat(e.field()).isEqualTo(campo));
  }
}

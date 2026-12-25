package com.mismetas.goal.domain;

import static java.time.DayOfWeek.FRIDAY;
import static java.time.DayOfWeek.MONDAY;
import static java.time.DayOfWeek.TUESDAY;
import static java.time.DayOfWeek.WEDNESDAY;
import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import java.time.DayOfWeek;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.util.Set;
import java.util.UUID;
import org.assertj.core.api.ThrowableAssert.ThrowingCallable;
import org.junit.jupiter.api.Test;

class GoalTest {

  private static final UUID ID = new UUID(0, 1);
  private static final UUID USUARIO = new UUID(0, 2);
  private static final LocalDate LUNES = LocalDate.parse("2026-12-07");
  private static final LocalDate HOY = LocalDate.parse("2026-12-25");
  private static final LocalDate LIMITE = HOY.plusDays(1);
  private static final Instant AHORA = Instant.parse("2026-12-25T12:00:00Z");
  private static final Set<DayOfWeek> DIAS = Set.of(MONDAY, WEDNESDAY, FRIDAY);

  private final Goal meta = crear("Leer", DIAS, LUNES);

  @Test
  void rf03_1_elTextoAdmiteDe1A120Caracteres() {
    assertThat(crear("  Leer  ", DIAS, LUNES).text()).isEqualTo("Leer");
    assertThat(crear("a".repeat(120), DIAS, LUNES).text()).hasSize(120);
    esInvalido("text", () -> crear("a".repeat(121), DIAS, LUNES));
    esInvalido("text", () -> crear("   ", DIAS, LUNES));
    esInvalido("text", () -> crear(null, DIAS, LUNES));
  }

  @Test
  void rf03_1_unEmojiCuentaComoUnCaracter() {
    assertThat(crear("🌱".repeat(120), DIAS, LUNES).text()).isNotEmpty();
    esInvalido("text", () -> crear("🌱".repeat(121), DIAS, LUNES));
  }

  @Test
  void rf03_1_rechazaElCaracterNuloQueLaBaseNoAdmite() {
    esInvalido("text", () -> crear("Le\0er", DIAS, LUNES));
  }

  @Test
  void rf03_2_exigeAlMenosUnDia() {
    esInvalido("days", () -> crear("Leer", Set.of(), LUNES));
    esInvalido("days", () -> crear("Leer", null, LUNES));
  }

  @Test
  void rf03_3_losDetallesTienenLimiteYEnBlancoQuedanVacios() {
    var details = new GoalDetails("Leer", DayPart.NIGHT, " cena ", " ", "1 página", null);
    var creada = Goal.create(ID, USUARIO, details, DIAS, LUNES, LIMITE);
    assertThat(creada.details().cue()).isEqualTo("cena");
    assertThat(creada.details().why()).isNull();
    assertThat(creada.details().minimalVersion()).isEqualTo("1 página");

    esInvalido("cue", () -> new GoalDetails("a", DayPart.NIGHT, "a".repeat(121), null, null, null));
    esInvalido("why", () -> new GoalDetails("a", DayPart.NIGHT, null, "a".repeat(301), null, null));
    esInvalido(
        "minimalVersion",
        () -> new GoalDetails("a", DayPart.NIGHT, null, null, "a".repeat(121), null));
    esInvalido("dayPart", () -> new GoalDetails("a", null, null, null, null, null));
  }

  @Test
  void s05_rechazaFechasFuturasOImposibles() {
    assertThat(crear("Leer", DIAS, LIMITE).createdOn()).isEqualTo(LIMITE);
    esInvalido("effectiveFrom", () -> crear("Leer", DIAS, LIMITE.plusDays(1)));
    esInvalido("effectiveFrom", () -> crear("Leer", DIAS, LocalDate.parse("1999-12-31")));
    esInvalido("effectiveFrom", () -> crear("Leer", DIAS, null));
  }

  @Test
  void rf05_5_cadaFechaUsaElHorarioVigenteEseDia() {
    var martes = LocalDate.parse("2026-12-15");
    var cambiada = meta.reschedule(Set.of(TUESDAY), martes, LIMITE);

    assertThat(cambiada.isScheduledOn(LUNES)).isTrue();
    assertThat(cambiada.isScheduledOn(martes.minusDays(1))).isTrue();
    assertThat(cambiada.isScheduledOn(martes)).isTrue();
    assertThat(cambiada.isScheduledOn(martes.plusDays(1))).isFalse();
    assertThat(cambiada.isScheduledOn(LUNES.minusDays(7))).isFalse();
  }

  @Test
  void rf05_5_dosCambiosElMismoDiaDejanElUltimo() {
    var cambiada =
        meta.reschedule(Set.of(TUESDAY), HOY, LIMITE).reschedule(Set.of(FRIDAY), HOY, LIMITE);
    assertThat(cambiada.schedules())
        .containsExactly(new Schedule(LUNES, DIAS), new Schedule(HOY, Set.of(FRIDAY)));
  }

  @Test
  void rf03_5_losDiasNoCambianAntesDeLaCreacionNiEnElFuturo() {
    esInvalido("effectiveFrom", () -> meta.reschedule(DIAS, LUNES.minusDays(1), LIMITE));
    esInvalido("effectiveFrom", () -> meta.reschedule(DIAS, LIMITE.plusDays(1), LIMITE));
    esInvalido("effectiveFrom", () -> meta.reschedule(DIAS, null, LIMITE));
    esInvalido("days", () -> meta.reschedule(Set.of(), HOY, LIMITE));
  }

  @Test
  void rf08_2_borrarDosVecesConservaLaPrimeraFecha() {
    var borrada = meta.deleted(AHORA).deleted(AHORA.plusSeconds(60));
    assertThat(borrada.deletedAt()).isEqualTo(AHORA);
    assertThat(borrada.schedules()).isEqualTo(meta.schedules());
  }

  @Test
  void rf08_2_seRecuperaHastaCumplir30Dias() {
    var borrada = meta.deleted(AHORA);
    assertThat(borrada.isExpired(AHORA.plus(Duration.ofDays(29)))).isFalse();
    assertThat(borrada.isExpired(AHORA.plus(Duration.ofDays(30)).minusMillis(1))).isFalse();
    assertThat(borrada.isExpired(AHORA.plus(Duration.ofDays(30)))).isTrue();
    assertThat(meta.isExpired(AHORA)).isFalse();
  }

  @Test
  void rf05_6_losDiasEnBorradasNoCuentan() {
    var borrado = LocalDate.parse("2026-12-14");
    var recuperada = meta.deleted(AHORA).restored(borrado, false, HOY);

    assertThat(recuperada.deletedAt()).isNull();
    assertThat(recuperada.schedules())
        .containsExactly(
            new Schedule(LUNES, DIAS), new Schedule(borrado, Set.of()), new Schedule(HOY, DIAS));
    assertThat(recuperada.isScheduledOn(LocalDate.parse("2026-12-11"))).isTrue();
    assertThat(recuperada.isScheduledOn(borrado)).isFalse();
    assertThat(recuperada.isScheduledOn(LocalDate.parse("2026-12-23"))).isFalse();
    assertThat(recuperada.isScheduledOn(HOY)).isTrue();
  }

  @Test
  void s26_siElDiaDelBorradoSeCumplioLaPausaEmpiezaAlSiguiente() {
    var borrado = LocalDate.parse("2026-12-14");
    var recuperada = meta.deleted(AHORA).restored(borrado, true, HOY);
    assertThat(recuperada.isScheduledOn(borrado)).isTrue();
    assertThat(recuperada.isScheduledOn(LocalDate.parse("2026-12-16"))).isFalse();
  }

  @Test
  void s26_recuperarElMismoDiaNoDejaPausa() {
    assertThat(meta.deleted(AHORA).restored(HOY, false, HOY).schedules())
        .isEqualTo(meta.schedules());
    assertThat(meta.deleted(AHORA).restored(HOY.minusDays(1), true, HOY).schedules())
        .isEqualTo(meta.schedules());
  }

  @Test
  void s26_unCambioDeDiasDuranteLaPausaSeAplicaAlRecuperar() {
    var borrado = LocalDate.parse("2026-12-14");
    var recuperada =
        meta.deleted(AHORA)
            .reschedule(Set.of(TUESDAY), LocalDate.parse("2026-12-16"), LIMITE)
            .restored(borrado, false, HOY);
    assertThat(recuperada.schedules())
        .containsExactly(
            new Schedule(LUNES, DIAS),
            new Schedule(borrado, Set.of()),
            new Schedule(HOY, Set.of(TUESDAY)));
  }

  @Test
  void s26_laPausaNoEmpiezaAntesDeLaCreacion() {
    var recuperada = meta.deleted(AHORA).restored(LUNES.minusDays(1), false, HOY);
    assertThat(recuperada.schedules())
        .containsExactly(new Schedule(LUNES, Set.of()), new Schedule(HOY, DIAS));
  }

  @Test
  void rf08_2_recuperarUnaMetaActivaNoLaCambia() {
    assertThat(meta.restored(LUNES, false, HOY)).isEqualTo(meta);
  }

  @Test
  void rnf05_elTextoDeLaMetaNoSaleEnLosRegistros() {
    assertThat(crear("secreto", DIAS, LUNES).toString()).doesNotContain("secreto");
    assertThat(crear("secreto", DIAS, LUNES).details().toString()).doesNotContain("secreto");
  }

  private static Goal crear(String texto, Set<DayOfWeek> dias, LocalDate desde) {
    var details = new GoalDetails(texto, DayPart.ANYTIME, null, null, null, null);
    return Goal.create(ID, USUARIO, details, dias, desde, LIMITE);
  }

  private static void esInvalido(String campo, ThrowingCallable accion) {
    assertThatThrownBy(accion)
        .isInstanceOfSatisfying(
            InvalidGoalException.class, e -> assertThat(e.field()).isEqualTo(campo));
  }
}

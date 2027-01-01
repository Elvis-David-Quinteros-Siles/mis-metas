package com.mismetas.goal.application;

import static java.time.DayOfWeek.FRIDAY;
import static java.time.DayOfWeek.MONDAY;
import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.mismetas.goal.application.port.in.Change;
import com.mismetas.goal.application.port.in.CreateGoalCommand;
import com.mismetas.goal.application.port.in.GoalResult;
import com.mismetas.goal.application.port.in.GoalUseCase;
import com.mismetas.goal.application.port.in.RecordCheckInCommand;
import com.mismetas.goal.application.port.in.UpdateGoalCommand;
import com.mismetas.goal.domain.CheckInStatus;
import com.mismetas.goal.domain.DayPart;
import com.mismetas.goal.domain.Goal;
import com.mismetas.goal.domain.GoalDetails;
import com.mismetas.goal.domain.InvalidGoalException;
import com.mismetas.goal.domain.Mark;
import com.mismetas.goal.domain.Rhythm;
import com.mismetas.goal.domain.Schedule;
import java.time.DayOfWeek;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.util.Set;
import java.util.UUID;
import org.assertj.core.api.ThrowableAssert.ThrowingCallable;
import org.junit.jupiter.api.Test;

class GoalServiceTest {

  private static final UUID ANA = new UUID(0, 1);
  private static final UUID LUIS = new UUID(0, 2);
  private static final UUID META = new UUID(0, 10);
  private static final LocalDate CREADA = LocalDate.parse("2026-12-07");
  private static final Set<DayOfWeek> DIAS = Set.of(MONDAY, FRIDAY);

  private final GoalFakes fakes = new GoalFakes();
  private final GoalUseCase metas = fakes.service();

  @Test
  void rf03_1_crearGuardaLaMetaConSuRevision() {
    var creada = guardada(crear(ANA, META));
    assertThat(creada.revision()).isEqualTo(1);
    assertThat(creada.createdOn()).isEqualTo(CREADA);
    assertThat(fakes.goals).containsValue(creada);
  }

  @Test
  void rf12_1_crearConUnIdPropioYaUsadoDevuelveLaMetaActual() {
    var creada = guardada(crear(ANA, META));
    assertThat(crear(ANA, META)).isEqualTo(new GoalResult.Conflict(creada));
  }

  @Test
  void rf01_crearConUnIdAjenoNoRevelaNiCambiaNada() {
    var creada = guardada(crear(ANA, META));
    esInvalido("id", () -> crear(LUIS, META));
    assertThat(fakes.goals).containsOnlyKeys(META).containsValue(creada);
  }

  @Test
  void rf03_editarCambiaSoloLosCamposEnviados() {
    crear(ANA, META);
    var editada =
        guardada(
            metas.update(
                ANA, UUID.randomUUID(), cambios(1, Change.keep(), Change.to(null), Change.keep())));
    assertThat(editada.text()).isEqualTo("Leer");
    assertThat(editada.details().cue()).isNull();
    assertThat(editada.details().why()).isEqualTo("Me relaja");
    assertThat(editada.schedules()).containsExactly(new Schedule(CREADA, DIAS));
    assertThat(editada.revision()).isEqualTo(2);
  }

  @Test
  void rf03_elTextoNoSePuedeBorrar() {
    crear(ANA, META);
    esInvalido(
        "text",
        () ->
            metas.update(
                ANA, UUID.randomUUID(), cambios(1, Change.to(null), Change.keep(), Change.keep())));
  }

  @Test
  void rf03_5_cambiarLosDiasExigeDesdeCuando() {
    crear(ANA, META);
    var sinFecha = cambios(1, Change.keep(), Change.keep(), Change.to(Rhythm.on(Set.of(MONDAY))));
    esInvalido("effectiveFrom", () -> metas.update(ANA, UUID.randomUUID(), sinFecha));
  }

  @Test
  void rf12_unaRevisionAnteriorEsConflictoYDevuelveLaActual() {
    crear(ANA, META);
    var actual =
        guardada(
            metas.update(
                ANA,
                UUID.randomUUID(),
                cambios(1, Change.to("Leer más"), Change.keep(), Change.keep())));
    var tarde =
        metas.update(
            ANA, UUID.randomUUID(), cambios(1, Change.to("Otro"), Change.keep(), Change.keep()));
    assertThat(tarde).isEqualTo(new GoalResult.Conflict(actual));
    assertThat(fakes.revision).isEqualTo(2);
  }

  @Test
  void rf01_unaMetaAjenaRespondeIgualQueUnaInexistente() {
    crear(ANA, META);
    var editar = cambios(1, Change.to("x"), Change.keep(), Change.keep());
    assertThat(metas.update(LUIS, UUID.randomUUID(), editar)).isEqualTo(new GoalResult.NotFound());
    assertThat(metas.delete(LUIS, UUID.randomUUID(), META)).isEqualTo(new GoalResult.NotFound());
    assertThat(metas.restore(LUIS, UUID.randomUUID(), META)).isEqualTo(new GoalResult.NotFound());
    assertThat(metas.recordCheckIn(LUIS, UUID.randomUUID(), marcar(20, CREADA, CheckInStatus.DONE)))
        .isEmpty();
    assertThat(fakes.revision).isEqualTo(1);
  }

  @Test
  void rf08_2_seBorraYSeRecuperaConPausaEnLaZonaDeLaPersona() {
    crear(ANA, META);
    // En La Paz todavía es 14 de diciembre.
    fakes.now = Instant.parse("2026-12-15T02:00:00Z");
    assertThat(guardada(metas.delete(ANA, UUID.randomUUID(), META)).deletedAt())
        .isEqualTo(fakes.now);

    fakes.now = Instant.parse("2026-12-26T02:00:00Z");
    var recuperada = guardada(metas.restore(ANA, UUID.randomUUID(), META));
    assertThat(recuperada.deletedAt()).isNull();
    assertThat(recuperada.revision()).isEqualTo(3);
    assertThat(recuperada.schedules())
        .containsExactly(
            new Schedule(CREADA, DIAS),
            new Schedule(LocalDate.parse("2026-12-14"), Set.of()),
            new Schedule(LocalDate.parse("2026-12-25"), DIAS));
  }

  @Test
  void s26_siSeCumplioElDiaDelBorradoEseDiaCuenta() {
    crear(ANA, META);
    fakes.now = Instant.parse("2026-12-14T15:00:00Z");
    metas.recordCheckIn(
        ANA, UUID.randomUUID(), marcar(20, LocalDate.parse("2026-12-14"), CheckInStatus.MINIMAL));
    metas.delete(ANA, UUID.randomUUID(), META);
    fakes.now = Instant.parse("2026-12-25T15:00:00Z");
    var recuperada = guardada(metas.restore(ANA, UUID.randomUUID(), META));
    assertThat(recuperada.isScheduledOn(LocalDate.parse("2026-12-14"))).isTrue();
    assertThat(recuperada.isScheduledOn(LocalDate.parse("2026-12-18"))).isFalse();
  }

  @Test
  void rf08_3_despuesDe30DiasYaNoExisteAunqueFalteLaLimpieza() {
    crear(ANA, META);
    metas.delete(ANA, UUID.randomUUID(), META);
    fakes.now = fakes.now.plus(Duration.ofDays(30));
    assertThat(metas.restore(ANA, UUID.randomUUID(), META)).isEqualTo(new GoalResult.NotFound());
    assertThat(metas.recordCheckIn(ANA, UUID.randomUUID(), marcar(20, CREADA, CheckInStatus.DONE)))
        .isEmpty();
  }

  @Test
  void rf04_2_desmarcarGuardaNone() {
    crear(ANA, META);
    metas.recordCheckIn(ANA, UUID.randomUUID(), marcar(20, CREADA, CheckInStatus.DONE));
    var desmarcado =
        metas
            .recordCheckIn(ANA, UUID.randomUUID(), marcar(20, CREADA, CheckInStatus.NONE))
            .orElseThrow();
    assertThat(desmarcado.status()).isEqualTo(CheckInStatus.NONE);
    assertThat(desmarcado.revision()).isEqualTo(3);
    assertThat(fakes.checkIns).hasSize(1);
  }

  @Test
  void s13_otroIdParaElMismoDiaActualizaElPrimero() {
    crear(ANA, META);
    metas.recordCheckIn(ANA, UUID.randomUUID(), marcar(20, CREADA, CheckInStatus.DONE));
    var segundo =
        metas
            .recordCheckIn(ANA, UUID.randomUUID(), marcar(21, CREADA, CheckInStatus.MINIMAL))
            .orElseThrow();
    assertThat(segundo.id()).isEqualTo(new UUID(0, 20));
    assertThat(segundo.status()).isEqualTo(CheckInStatus.MINIMAL);
  }

  @Test
  void s13_unIdYaUsadoEnOtroDiaSeRechaza() {
    crear(ANA, META);
    metas.recordCheckIn(ANA, UUID.randomUUID(), marcar(20, CREADA, CheckInStatus.DONE));
    esInvalido(
        "id",
        () ->
            metas.recordCheckIn(
                ANA, UUID.randomUUID(), marcar(20, CREADA.plusDays(1), CheckInStatus.DONE)));
  }

  @Test
  void s17_seAceptaUnRegistroDeUnaMetaBorrada() {
    crear(ANA, META);
    metas.delete(ANA, UUID.randomUUID(), META);
    assertThat(metas.recordCheckIn(ANA, UUID.randomUUID(), marcar(20, CREADA, CheckInStatus.DONE)))
        .isPresent();
  }

  @Test
  void s05_elLimiteEsLaFechaMasAdelantadaDelMundo() {
    crear(ANA, META);
    var manana = LocalDate.parse("2026-12-26");
    assertThat(metas.recordCheckIn(ANA, UUID.randomUUID(), marcar(20, manana, CheckInStatus.DONE)))
        .isPresent();
    esInvalido(
        "localDate",
        () ->
            metas.recordCheckIn(
                ANA, UUID.randomUUID(), marcar(21, manana.plusDays(1), CheckInStatus.DONE)));
  }

  @Test
  void rf07_5_unaFotoInexistenteSeRechaza() {
    var details = new GoalDetails("Leer", DayPart.NIGHT, null, null, null, new UUID(0, 99));
    esInvalido(
        "photoId",
        () ->
            metas.create(
                ANA,
                UUID.randomUUID(),
                new CreateGoalCommand(META, details, Rhythm.on(DIAS), CREADA)));
  }

  private GoalResult crear(UUID persona, UUID id) {
    var details = new GoalDetails("Leer", DayPart.NIGHT, "La cena", "Me relaja", null, null);
    return metas.create(
        persona, UUID.randomUUID(), new CreateGoalCommand(id, details, Rhythm.on(DIAS), CREADA));
  }

  private static UpdateGoalCommand cambios(
      int revision, Change<String> texto, Change<String> rutina, Change<Rhythm> dias) {
    return new UpdateGoalCommand(
        META,
        revision,
        texto,
        Change.keep(),
        rutina,
        Change.keep(),
        Change.keep(),
        Change.keep(),
        Change.keep(),
        Change.keep(),
        Change.keep(),
        Change.keep(),
        Change.keep(),
        Change.keep(),
        Change.keep(),
        dias,
        null,
        Change.keep(),
        null);
  }

  private static RecordCheckInCommand marcar(long id, LocalDate fecha, CheckInStatus estado) {
    return new RecordCheckInCommand(
        new UUID(0, id), META, fecha, new Mark(estado, false, null, null, null));
  }

  private static Goal guardada(GoalResult resultado) {
    assertThat(resultado).isInstanceOf(GoalResult.Saved.class);
    return ((GoalResult.Saved) resultado).goal();
  }

  private static void esInvalido(String campo, ThrowingCallable accion) {
    assertThatThrownBy(accion)
        .isInstanceOfSatisfying(
            InvalidGoalException.class, e -> assertThat(e.field()).isEqualTo(campo));
  }
}

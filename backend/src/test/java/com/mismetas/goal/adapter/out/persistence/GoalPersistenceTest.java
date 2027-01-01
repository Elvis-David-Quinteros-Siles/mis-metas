package com.mismetas.goal.adapter.out.persistence;

import static org.assertj.core.api.Assertions.assertThat;

import com.mismetas.IntegrationTest;
import com.mismetas.auth.application.port.in.AccountUseCase;
import com.mismetas.auth.application.port.in.RegisterUseCase;
import com.mismetas.goal.application.port.in.Change;
import com.mismetas.goal.application.port.in.CreateGoalCommand;
import com.mismetas.goal.application.port.in.GoalResult;
import com.mismetas.goal.application.port.in.GoalUseCase;
import com.mismetas.goal.application.port.in.RecordCheckInCommand;
import com.mismetas.goal.application.port.in.UpdateGoalCommand;
import com.mismetas.goal.application.port.out.CheckInRepositoryPort;
import com.mismetas.goal.application.port.out.GoalRepositoryPort;
import com.mismetas.goal.domain.CheckInStatus;
import com.mismetas.goal.domain.DayPart;
import com.mismetas.goal.domain.Goal;
import com.mismetas.goal.domain.GoalDetails;
import com.mismetas.goal.domain.Mark;
import com.mismetas.goal.domain.Rhythm;
import java.time.DayOfWeek;
import java.time.LocalDate;
import java.util.Set;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.simple.JdbcClient;

@IntegrationTest
class GoalPersistenceTest {

  private static final LocalDate CREADA = LocalDate.parse("2026-01-05");
  private static final String CLAVE = "una clave larga";

  @Autowired GoalUseCase metas;
  @Autowired GoalRepositoryPort repositorio;
  @Autowired CheckInRepositoryPort registros;
  @Autowired RegisterUseCase registro;
  @Autowired AccountUseCase cuentas;
  @Autowired JdbcClient jdbc;

  @Test
  void rf03_laMetaGuardadaSeLeeIgual() {
    var ana = persona();
    var creada = crear(ana);
    assertThat(repositorio.find(ana, creada.id())).contains(creada);

    var editada =
        guardada(
            metas.update(
                ana,
                UUID.randomUUID(),
                new UpdateGoalCommand(
                    creada.id(),
                    creada.revision(),
                    Change.to("Leer 🌱"),
                    Change.to(DayPart.MORNING),
                    Change.to(null),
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
                    Change.to(Rhythm.on(Set.of(DayOfWeek.SUNDAY))),
                    CREADA.plusDays(10),
                    Change.keep(),
                    null)));
    assertThat(repositorio.find(ana, creada.id())).contains(editada);
    assertThat(editada.schedules()).hasSize(2);
  }

  @Test
  void rf08_borrarYRecuperarSeGuardan() {
    var ana = persona();
    var meta = crear(ana);
    var borrada = guardada(metas.delete(ana, UUID.randomUUID(), meta.id()));
    assertThat(repositorio.find(ana, meta.id())).contains(borrada);
    var recuperada = guardada(metas.restore(ana, UUID.randomUUID(), meta.id()));
    assertThat(repositorio.find(ana, meta.id())).contains(recuperada);
    assertThat(recuperada.deletedAt()).isNull();
  }

  @Test
  void s13_soloHayUnRegistroPorMetaYFecha() {
    var ana = persona();
    var meta = crear(ana);
    var primero = marcar(ana, meta, CheckInStatus.DONE);
    marcar(ana, meta, CheckInStatus.NONE);
    var guardado = registros.find(ana, meta.id(), CREADA).orElseThrow();
    assertThat(guardado.id()).isEqualTo(primero);
    assertThat(guardado.status()).isEqualTo(CheckInStatus.NONE);
  }

  @Test
  void rf01_cadaPersonaTieneSusMetasYSusRevisiones() {
    var ana = persona();
    var luis = persona();
    var meta = crear(ana);
    marcar(ana, meta, CheckInStatus.DONE);

    assertThat(repositorio.find(luis, meta.id())).isEmpty();
    assertThat(registros.find(luis, meta.id(), CREADA)).isEmpty();
    assertThat(metas.delete(luis, UUID.randomUUID(), meta.id()))
        .isEqualTo(new GoalResult.NotFound());
    assertThat(crear(luis).revision()).isEqualTo(1);
  }

  @Test
  void rf01_6_borrarLaCuentaBorraSusMetas() {
    var ana = persona();
    var meta = crear(ana);
    marcar(ana, meta, CheckInStatus.DONE);
    assertThat(cuentas.deleteAccount(ana, CLAVE)).isTrue();
    for (var tabla : new String[] {"check_ins", "goal_schedules"}) {
      assertThat(contar("select count(*) from " + tabla + " where goal_id = ?", meta.id()))
          .isZero();
    }
    assertThat(contar("select count(*) from goals where id = ?", meta.id())).isZero();
  }

  private int contar(String consulta, UUID id) {
    return jdbc.sql(consulta).param(id).query(Integer.class).single();
  }

  private UUID persona() {
    var correo = "m" + UUID.randomUUID() + "@ejemplo.com";
    registro.register(correo, CLAVE, "America/La_Paz");
    return jdbc.sql("select id from users where email = ?")
        .param(correo)
        .query(UUID.class)
        .single();
  }

  private Goal crear(UUID persona) {
    var details = new GoalDetails("Leer", DayPart.NIGHT, "La cena", "Me relaja", "1 página", null);
    var dias = Set.of(DayOfWeek.MONDAY, DayOfWeek.FRIDAY);
    return guardada(
        metas.create(
            persona,
            UUID.randomUUID(),
            new CreateGoalCommand(UUID.randomUUID(), details, Rhythm.on(dias), CREADA)));
  }

  private UUID marcar(UUID persona, Goal meta, CheckInStatus estado) {
    var command =
        new RecordCheckInCommand(
            UUID.randomUUID(), meta.id(), CREADA, new Mark(estado, false, null, null, null));
    return metas.recordCheckIn(persona, UUID.randomUUID(), command).orElseThrow().id();
  }

  private static Goal guardada(GoalResult resultado) {
    return ((GoalResult.Saved) resultado).goal();
  }
}

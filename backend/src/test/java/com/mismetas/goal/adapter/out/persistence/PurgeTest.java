package com.mismetas.goal.adapter.out.persistence;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.mismetas.IntegrationTest;
import com.mismetas.auth.application.port.in.RegisterUseCase;
import com.mismetas.auth.application.port.in.SessionCleanupUseCase;
import com.mismetas.goal.application.port.in.CreateGoalCommand;
import com.mismetas.goal.application.port.in.GoalUseCase;
import com.mismetas.goal.application.port.in.PurgeGoalsUseCase;
import com.mismetas.goal.application.port.in.RecordCheckInCommand;
import com.mismetas.goal.domain.CheckInStatus;
import com.mismetas.goal.domain.DayPart;
import com.mismetas.goal.domain.GoalDetails;
import com.mismetas.goal.domain.InvalidGoalException;
import com.mismetas.sync.application.port.in.ChangesUseCase;
import com.mismetas.sync.application.port.in.OperationCleanupUseCase;
import java.time.DayOfWeek;
import java.time.LocalDate;
import java.util.Set;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.simple.JdbcClient;

@IntegrationTest
class PurgeTest {

  private static final LocalDate CREADA = LocalDate.parse("2026-01-05");

  @Autowired GoalUseCase metas;
  @Autowired PurgeGoalsUseCase limpieza;
  @Autowired OperationCleanupUseCase operaciones;
  @Autowired SessionCleanupUseCase sesiones;
  @Autowired ChangesUseCase cambios;
  @Autowired RegisterUseCase registro;
  @Autowired JdbcClient jdbc;

  private UUID ana;

  @BeforeEach
  void registrar() {
    var correo = "p" + UUID.randomUUID() + "@ejemplo.com";
    registro.register(correo, "una clave larga", "America/La_Paz");
    ana = jdbc.sql("select id from users where email = ?").param(correo).query(UUID.class).single();
  }

  @Test
  void rf08_3_seEliminaAlCumplir30DiasPeroNoAntes() {
    var reciente = borradaHace("29 days 23 hours");
    var vencida = borradaHace("30 days");
    limpiar();
    assertThat(contar("goals", "id", reciente)).isEqualTo(1);
    assertThat(contar("goals", "id", vencida)).isZero();
    assertThat(contar("goal_schedules", "goal_id", vencida)).isZero();
    assertThat(contar("check_ins", "goal_id", vencida)).isZero();
  }

  @Test
  void s16_losOtrosTelefonosSabenQueSeElimino() {
    var vencida = borradaHace("31 days");
    int antes = cambios.changes(ana, 0, 200).nextRevision();
    limpiar();
    var pagina = cambios.changes(ana, antes, 200);
    assertThat(pagina.purgedGoalIds()).containsExactly(vencida);
    assertThat(pagina.nextRevision()).isEqualTo(antes + 1);
    assertThat(cambios.changes(ana, pagina.nextRevision(), 200).purgedGoalIds()).isEmpty();
  }

  @Test
  void rf08_3_unaMetaRecuperadaAntesDeLimpiarSeConserva() {
    var meta = borradaHace("31 days");
    var pendientes = limpieza.findExpired();
    jdbc.sql("update goals set deleted_at = null where id = ?").param(meta).update();
    pendientes.forEach(limpieza::purge);
    assertThat(contar("goals", "id", meta)).isEqualTo(1);
  }

  @Test
  void s16_unaMetaEliminadaNoSePuedeVolverACrear() {
    var vencida = borradaHace("31 days");
    limpiar();
    assertThatThrownBy(() -> crear(vencida)).isInstanceOf(InvalidGoalException.class);
  }

  @Test
  void rf08_3_soloQuedaElIdSinTextos() {
    var columnas =
        jdbc.sql(
                "select column_name from information_schema.columns where table_name = 'purged_goals'")
            .query(String.class)
            .list();
    assertThat(columnas).containsExactlyInAnyOrder("goal_id", "user_id", "revision");
  }

  @Test
  void p07_lasOperacionesSeOlvidanALos90Dias() {
    crear(UUID.randomUUID());
    envejecerOperaciones("89 days 23 hours");
    operaciones.deleteOld();
    assertThat(contar("applied_operations", "user_id", ana)).isEqualTo(1);
    envejecerOperaciones("90 days 1 minute");
    operaciones.deleteOld();
    assertThat(contar("applied_operations", "user_id", ana)).isZero();
  }

  @Test
  void rf01_lasSesionesVencidasSeEliminan() {
    sesiones.deleteExpired();
    assertThat(contar("refresh_sessions", "user_id", ana)).isEqualTo(1);
    jdbc.sql(
            "update refresh_sessions set expires_at = now() - interval '1 minute' where user_id = ?")
        .param(ana)
        .update();
    sesiones.deleteExpired();
    assertThat(contar("refresh_sessions", "user_id", ana)).isZero();
  }

  private void limpiar() {
    limpieza.findExpired().forEach(limpieza::purge);
  }

  private UUID borradaHace(String tiempo) {
    var id = UUID.randomUUID();
    crear(id);
    metas.recordCheckIn(
        ana,
        UUID.randomUUID(),
        new RecordCheckInCommand(UUID.randomUUID(), id, CREADA, CheckInStatus.DONE, false));
    metas.delete(ana, UUID.randomUUID(), id);
    jdbc.sql("update goals set deleted_at = now() - cast(? as interval) where id = ?")
        .param(tiempo)
        .param(id)
        .update();
    return id;
  }

  private void crear(UUID id) {
    var details = new GoalDetails("Leer", DayPart.NIGHT, null, null, null, null);
    metas.create(
        ana,
        UUID.randomUUID(),
        new CreateGoalCommand(id, details, Set.of(DayOfWeek.MONDAY), CREADA));
  }

  private void envejecerOperaciones(String tiempo) {
    jdbc.sql(
            "update applied_operations set applied_at = now() - cast(? as interval) where user_id = ?")
        .param(tiempo)
        .param(ana)
        .update();
  }

  private int contar(String tabla, String columna, UUID id) {
    return jdbc.sql("select count(*) from " + tabla + " where " + columna + " = ?")
        .param(id)
        .query(Integer.class)
        .single();
  }
}

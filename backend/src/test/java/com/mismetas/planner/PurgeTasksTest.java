package com.mismetas.planner;

import static org.assertj.core.api.Assertions.assertThat;

import com.mismetas.IntegrationTest;
import com.mismetas.auth.application.port.in.RegisterUseCase;
import com.mismetas.planner.application.port.in.PlannerUseCase;
import com.mismetas.planner.application.port.in.PurgeTasksUseCase;
import com.mismetas.planner.domain.Task;
import com.mismetas.shared.application.port.out.ClockPort;
import com.mismetas.sync.application.port.in.ChangesUseCase;
import java.time.LocalDate;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.simple.JdbcClient;

/** S-111: una tarea hecha queda 30 días en «Hechas». */
@IntegrationTest
class PurgeTasksTest {

  @Autowired PlannerUseCase planes;
  @Autowired PurgeTasksUseCase limpieza;
  @Autowired ChangesUseCase cambios;
  @Autowired RegisterUseCase registro;
  @Autowired ClockPort reloj;
  @Autowired JdbcClient jdbc;

  private UUID ana;

  @BeforeEach
  void registrar() {
    var correo = "t" + UUID.randomUUID() + "@ejemplo.com";
    registro.register(correo, "una clave larga", "America/La_Paz");
    ana = jdbc.sql("select id from users where email = ?").param(correo).query(UUID.class).single();
  }

  @Test
  void s111_seQuitanLasHechasHaceMasDe30Dias() {
    var vieja = tarea(hace(31));
    var reciente = tarea(hace(30));
    var sinHacer = tarea(null);
    int antes = cambios.changes(ana, 0, 200).nextRevision();
    limpiar();
    var pagina = cambios.changes(ana, antes, 200);
    // Los demás teléfonos se enteran, y su texto ya no está.
    assertThat(pagina.tasks()).extracting(Task::id).containsExactly(vieja.id());
    assertThat(pagina.tasks().getFirst().removed()).isTrue();
    assertThat(pagina.tasks().getFirst().text()).isEmpty();
    assertThat(cambios.changes(ana, 0, 200).tasks()).contains(reciente, sinHacer);
    // Ya no queda nada que quitar.
    limpiar();
    assertThat(cambios.changes(ana, pagina.nextRevision(), 200).tasks()).isEmpty();
  }

  @Test
  void s111_unaTareaDesmarcadaAntesDeLimpiarSeConserva() {
    var tarea = tarea(hace(40));
    var pendientes = limpieza.findOld();
    var desmarcada = new Task(tarea.id(), ana, "Pagar", null, null, false, 0);
    var guardada = planes.saveTask(UUID.randomUUID(), desmarcada);
    pendientes.forEach(limpieza::purge);
    assertThat(cambios.changes(ana, 0, 200).tasks()).containsExactly(guardada);
  }

  private LocalDate hace(int dias) {
    return LocalDate.ofInstant(reloj.now(), java.time.ZoneOffset.UTC).minusDays(dias);
  }

  private Task tarea(LocalDate hecha) {
    var tarea = new Task(UUID.randomUUID(), ana, "Pagar", null, hecha, false, 0);
    return planes.saveTask(UUID.randomUUID(), tarea);
  }

  private void limpiar() {
    limpieza.findOld().forEach(limpieza::purge);
  }
}

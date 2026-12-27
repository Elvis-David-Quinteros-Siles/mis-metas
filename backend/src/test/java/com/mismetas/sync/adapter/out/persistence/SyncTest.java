package com.mismetas.sync.adapter.out.persistence;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.mismetas.IntegrationTest;
import com.mismetas.auth.application.port.in.RegisterUseCase;
import com.mismetas.goal.application.port.in.Change;
import com.mismetas.goal.application.port.in.CreateGoalCommand;
import com.mismetas.goal.application.port.in.GoalResult;
import com.mismetas.goal.application.port.in.GoalUseCase;
import com.mismetas.goal.application.port.in.RecordCheckInCommand;
import com.mismetas.goal.application.port.in.UpdateGoalCommand;
import com.mismetas.goal.domain.CheckIn;
import com.mismetas.goal.domain.CheckInStatus;
import com.mismetas.goal.domain.DayPart;
import com.mismetas.goal.domain.Goal;
import com.mismetas.goal.domain.GoalDetails;
import com.mismetas.goal.domain.InvalidGoalException;
import com.mismetas.sync.application.port.in.ChangesUseCase;
import java.time.DayOfWeek;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Set;
import java.util.UUID;
import java.util.concurrent.Callable;
import java.util.concurrent.Executors;
import java.util.stream.IntStream;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.simple.JdbcClient;

@IntegrationTest
class SyncTest {

  private static final LocalDate CREADA = LocalDate.parse("2026-01-05");

  @Autowired GoalUseCase metas;
  @Autowired ChangesUseCase cambios;
  @Autowired RegisterUseCase registro;
  @Autowired JdbcClient jdbc;

  private UUID ana;

  @BeforeEach
  void registrar() {
    ana = persona();
  }

  @Test
  void rf12_1_repetirUnaOperacionNoRepiteElCambio() {
    var operacion = UUID.randomUUID();
    var comando = nueva(UUID.randomUUID());
    var primera = guardada(metas.create(ana, operacion, comando));
    assertThat(guardada(metas.create(ana, operacion, comando))).isEqualTo(primera);
    assertThat(revision()).isEqualTo(1);
  }

  @Test
  void p07_repetirDevuelveElEstadoActual() {
    var operacion = UUID.randomUUID();
    var comando = nueva(UUID.randomUUID());
    metas.create(ana, operacion, comando);
    var editada = guardada(editar(comando.id(), 1, "Leer más"));
    assertThat(guardada(metas.create(ana, operacion, comando))).isEqualTo(editada);
  }

  @Test
  void rf12_1_repetirUnRegistroNoLoDuplica() {
    var meta = crear();
    var operacion = UUID.randomUUID();
    var comando = marcar(meta, UUID.randomUUID(), CREADA);
    var primero = metas.recordCheckIn(ana, operacion, comando).orElseThrow();
    assertThat(metas.recordCheckIn(ana, operacion, comando)).contains(primero);
    assertThat(revision()).isEqualTo(2);
  }

  @Test
  void s13_repetirUnRegistroQueAdoptoOtroIdDevuelveElAdoptado() {
    var meta = crear();
    var primero = registrar(marcar(meta, UUID.randomUUID(), CREADA));
    var operacion = UUID.randomUUID();
    var otroTelefono = marcar(meta, UUID.randomUUID(), CREADA);
    metas.recordCheckIn(ana, operacion, otroTelefono);
    assertThat(metas.recordCheckIn(ana, operacion, otroTelefono).orElseThrow().id())
        .isEqualTo(primero.id());
  }

  @Test
  void rf12_unaOperacionNoSirveParaOtroCambio() {
    var operacion = UUID.randomUUID();
    var meta = guardada(metas.create(ana, operacion, nueva(UUID.randomUUID())));
    assertThatThrownBy(() -> metas.create(ana, operacion, nueva(UUID.randomUUID())))
        .isInstanceOf(InvalidGoalException.class);
    assertThatThrownBy(
            () -> metas.recordCheckIn(ana, operacion, marcar(meta, UUID.randomUUID(), CREADA)))
        .isInstanceOf(InvalidGoalException.class);
  }

  @Test
  void s15_unConflictoNoSeGuardaComoAplicado() {
    var meta = crear();
    editar(meta.id(), 1, "Leer más");
    var operacion = UUID.randomUUID();
    assertThat(metas.update(ana, operacion, texto(meta.id(), 1, "Otro")))
        .isInstanceOf(GoalResult.Conflict.class);
    assertThat(guardada(metas.update(ana, operacion, texto(meta.id(), 2, "Otro"))).text())
        .isEqualTo("Otro");
  }

  @Test
  void rf01_dosPersonasPuedenUsarElMismoIdDeOperacion() {
    var operacion = UUID.randomUUID();
    metas.create(ana, operacion, nueva(UUID.randomUUID()));
    assertThat(metas.create(persona(), operacion, nueva(UUID.randomUUID())))
        .isInstanceOf(GoalResult.Saved.class);
  }

  @Test
  void p07_lasOperacionesNoGuardanTextos() {
    crear();
    var columnas =
        jdbc.sql(
                """
                select column_name from information_schema.columns
                where table_name = 'applied_operations'
                """)
            .query(String.class)
            .list();
    assertThat(columnas)
        .containsExactlyInAnyOrder(
            "operation_id",
            "user_id",
            "entity_type",
            "entity_id",
            "entity_date",
            "revision",
            "applied_at");
  }

  @Test
  void rf12_1_laMismaOperacionALaVezSeAplicaUnaVez() throws Exception {
    var operacion = UUID.randomUUID();
    var comando = nueva(UUID.randomUUID());
    var resultados = aLaVez(6, i -> metas.create(ana, operacion, comando));
    assertThat(resultados).allMatch(r -> r instanceof GoalResult.Saved);
    assertThat(revision()).isEqualTo(1);
  }

  @Test
  void rf12_dosEdicionesALaVezSoloGuardanUna() throws Exception {
    var meta = crear();
    var resultados = aLaVez(6, i -> editar(meta.id(), 1, "Texto " + i));
    assertThat(resultados).filteredOn(r -> r instanceof GoalResult.Saved).hasSize(1);
    assertThat(resultados).filteredOn(r -> r instanceof GoalResult.Conflict).hasSize(5);
  }

  @Test
  void rf12_2_changesEntregaTodoEnOrdenYPorPaginas() {
    var primera = crear();
    var registros = new ArrayList<CheckIn>();
    for (int dia = 0; dia < 5; dia++) {
      registros.add(registrar(marcar(primera, UUID.randomUUID(), CREADA.plusDays(dia))));
    }
    var segunda = crear();

    var vistas = new ArrayList<Integer>();
    int desde = 0;
    boolean hayMas = true;
    while (hayMas) {
      var pagina = cambios.changes(ana, desde, 2);
      assertThat(pagina.goals().size() + pagina.checkIns().size()).isLessThanOrEqualTo(2);
      var revisiones = new ArrayList<Integer>();
      pagina.goals().forEach(g -> revisiones.add(g.revision()));
      pagina.checkIns().forEach(c -> revisiones.add(c.revision()));
      Collections.sort(revisiones);
      vistas.addAll(revisiones);
      assertThat(pagina.nextRevision()).isEqualTo(revisiones.getLast());
      desde = pagina.nextRevision();
      hayMas = pagina.hasMore();
    }
    assertThat(vistas).containsExactly(1, 2, 3, 4, 5, 6, 7);

    var todo = cambios.changes(ana, 0, 200);
    assertThat(todo.goals()).containsExactly(primera, segunda);
    assertThat(todo.checkIns()).containsExactlyElementsOf(registros);
    assertThat(todo.hasMore()).isFalse();
  }

  @Test
  void rf12_2_sinNovedadesConservaLaRevision() {
    crear();
    var pagina = cambios.changes(ana, 1, 200);
    assertThat(pagina.goals()).isEmpty();
    assertThat(pagina.nextRevision()).isEqualTo(1);
    assertThat(pagina.hasMore()).isFalse();
  }

  @Test
  void rf12_2_elTamanoDePaginaTieneLimites() {
    crear();
    crear();
    assertThat(cambios.changes(ana, 0, 0).goals()).hasSize(1);
    assertThat(cambios.changes(ana, 0, Integer.MAX_VALUE).goals()).hasSize(2);
  }

  @Test
  void rf01_changesSoloEntregaLoPropio() {
    registrar(marcar(crear(), UUID.randomUUID(), CREADA));
    var ajeno = cambios.changes(persona(), 0, 200);
    assertThat(ajeno.goals()).isEmpty();
    assertThat(ajeno.checkIns()).isEmpty();
  }

  private static <T> List<T> aLaVez(int veces, java.util.function.IntFunction<T> accion)
      throws Exception {
    try (var hilos = Executors.newFixedThreadPool(veces)) {
      List<Callable<T>> tareas =
          IntStream.range(0, veces).mapToObj(i -> (Callable<T>) () -> accion.apply(i)).toList();
      var resultados = new ArrayList<T>();
      for (var futuro : hilos.invokeAll(tareas)) {
        resultados.add(futuro.get());
      }
      return resultados;
    }
  }

  private int revision() {
    return jdbc.sql("select sync_revision from users where id = ?")
        .param(ana)
        .query(Integer.class)
        .single();
  }

  private UUID persona() {
    var correo = "s" + UUID.randomUUID() + "@ejemplo.com";
    registro.register(correo, "una clave larga", "America/La_Paz");
    return jdbc.sql("select id from users where email = ?")
        .param(correo)
        .query(UUID.class)
        .single();
  }

  private Goal crear() {
    return guardada(metas.create(ana, UUID.randomUUID(), nueva(UUID.randomUUID())));
  }

  private CheckIn registrar(RecordCheckInCommand comando) {
    return metas.recordCheckIn(ana, UUID.randomUUID(), comando).orElseThrow();
  }

  private GoalResult editar(UUID id, int revision, String texto) {
    return metas.update(ana, UUID.randomUUID(), texto(id, revision, texto));
  }

  private static CreateGoalCommand nueva(UUID id) {
    var details = new GoalDetails("Leer", DayPart.NIGHT, null, null, null, null);
    return new CreateGoalCommand(id, details, Set.of(DayOfWeek.MONDAY), CREADA);
  }

  private static UpdateGoalCommand texto(UUID id, int revision, String texto) {
    return new UpdateGoalCommand(
        id,
        revision,
        Change.to(texto),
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
        null,
        Change.keep());
  }

  private static RecordCheckInCommand marcar(Goal meta, UUID id, LocalDate fecha) {
    return new RecordCheckInCommand(id, meta.id(), fecha, CheckInStatus.DONE, false);
  }

  private static Goal guardada(GoalResult resultado) {
    assertThat(resultado).isInstanceOf(GoalResult.Saved.class);
    return ((GoalResult.Saved) resultado).goal();
  }
}

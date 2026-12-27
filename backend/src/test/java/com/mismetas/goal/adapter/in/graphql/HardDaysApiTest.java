package com.mismetas.goal.adapter.in.graphql;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;

import com.jayway.jsonpath.JsonPath;
import com.mismetas.IntegrationTest;
import java.nio.charset.StandardCharsets;
import java.time.LocalDate;
import java.time.ZoneOffset;
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.test.web.servlet.MockMvc;
import tools.jackson.databind.json.JsonMapper;

/** RF-16 en la API: descansos, «Hoy no puedo» y «Empezar de nuevo». */
@IntegrationTest
class HardDaysApiTest {

  private static final String LUNES = "2026-01-05";
  private static final String CREAR =
      """
      mutation($op: ID!, $input: CreateGoalInput!) { r: createGoal(operationId: $op, input: $input) {
        goal { id revision restartedOn } errors { code field } } }
      """;
  private static final String EDITAR =
      """
      mutation($op: ID!, $input: UpdateGoalInput!) { r: updateGoal(operationId: $op, input: $input) {
        goal { id text revision restartedOn } errors { code field } } }
      """;
  private static final String MARCAR =
      """
      mutation($op: ID!, $input: CheckInInput!) { r: recordCheckIn(operationId: $op, input: $input) {
        checkIn { id status skipped revision } errors { code field } } }
      """;
  private static final String DESCANSAR =
      """
      mutation($op: ID!, $input: RestDayInput!) { r: setRestDay(operationId: $op, input: $input) {
        restDay { localDate resting revision } errors { code field } } }
      """;
  private static final String CAMBIOS =
      """
      query($desde: Int!, $first: Int!) { r: changes(sinceRevision: $desde, first: $first) {
        goals { id revision restartedOn } checkIns { status skipped revision }
        restDays { localDate resting revision } nextRevision hasMore } }
      """;

  @Autowired MockMvc mvc;
  @Autowired JsonMapper json;
  @Autowired JdbcClient jdbc;

  private String ana;
  private final String meta = UUID.randomUUID().toString();

  @BeforeEach
  void preparar() throws Exception {
    ana = persona();
    crear(ana, meta);
  }

  @Test
  void rf16_1_unDescansoSeTomaYSeQuita() throws Exception {
    var tomado = descansar(ana, LUNES, true);
    assertThat(leer(tomado, "errors.length()")).isEqualTo(0);
    assertThat(leer(tomado, "restDay.localDate")).isEqualTo(LUNES);
    assertThat(leer(tomado, "restDay.resting")).isEqualTo(true);
    assertThat(leer(descansar(ana, LUNES, false), "restDay.resting")).isEqualTo(false);
    // Quitarlo no borra la fila: los otros teléfonos tienen que enterarse.
    assertThat(leer(cambios(ana, 0, 200), "restDays.length()")).isEqualTo(1);
    assertThat(leer(cambios(ana, 0, 200), "restDays[0].resting")).isEqualTo(false);
  }

  @Test
  void rf16_1_sePuedeTomarParaManianaPeroNoDespues() throws Exception {
    // Mañana en la zona horaria más adelantada (S-05).
    var maniana = LocalDate.now(ZoneOffset.ofHours(14)).plusDays(1);
    assertThat(leer(descansar(ana, maniana.toString(), true), "errors.length()")).isEqualTo(0);
    var lejos = descansar(ana, maniana.plusDays(1).toString(), true);
    assertThat(leer(lejos, "errors[0].code")).isEqualTo("VALIDATION");
    assertThat(leer(lejos, "errors[0].field")).isEqualTo("localDate");
    assertThat(leer(descansar(ana, "1999-12-31", true), "errors[0].code")).isEqualTo("VALIDATION");
  }

  @Test
  void rf12_1_repetirUnDescansoNoRepiteElCambio() throws Exception {
    var operacion = UUID.randomUUID().toString();
    var primero = descansar(ana, operacion, LUNES, true);
    descansar(ana, LUNES, false);
    // Devuelve cómo está ahora, sin volver a aplicarlo (P-07).
    var repetido = descansar(ana, operacion, LUNES, true);
    assertThat(leer(primero, "restDay.resting")).isEqualTo(true);
    assertThat(leer(repetido, "restDay.resting")).isEqualTo(false);
    assertThat(leer(repetido, "restDay.revision")).isEqualTo(3);
    // La misma operación no sirve para otro día.
    assertThat(leer(descansar(ana, operacion, "2026-01-06", true), "errors[0].field"))
        .isEqualTo("operationId");
  }

  @Test
  void rf16_2_noPuedoSeGuardaYSeDeshace() throws Exception {
    var respuesta = marcar(ana, meta, "NONE", true);
    assertThat(leer(respuesta, "checkIn.status")).isEqualTo("NONE");
    assertThat(leer(respuesta, "checkIn.skipped")).isEqualTo(true);
    assertThat(leer(cambios(ana, 0, 200), "checkIns[0].skipped")).isEqualTo(true);
    assertThat(leer(marcar(ana, meta, "NONE", false), "checkIn.skipped")).isEqualTo(false);
  }

  @Test
  void rf16_2_marcarQuitaElNoPuedo() throws Exception {
    marcar(ana, meta, "NONE", true);
    assertThat(leer(marcar(ana, meta, "DONE", null), "checkIn.skipped")).isEqualTo(false);
  }

  @Test
  void rf16_2_unaMetaCumplidaNoPuedeEstarOmitida() throws Exception {
    for (var estado : List.of("DONE", "MINIMAL")) {
      var respuesta = marcar(ana, meta, estado, true);
      assertThat(leer(respuesta, "errors[0].code")).isEqualTo("VALIDATION");
      assertThat(leer(respuesta, "errors[0].field")).isEqualTo("skipped");
    }
  }

  @Test
  void rf16_6_empezarDeNuevoSeGuardaConSuFecha() throws Exception {
    var respuesta = editar(ana, Map.of("id", meta, "baseRevision", 1, "restartedOn", "2026-02-02"));
    assertThat(leer(respuesta, "goal.restartedOn")).isEqualTo("2026-02-02");
    assertThat(leer(cambios(ana, 0, 200), "goals[0].restartedOn")).isEqualTo("2026-02-02");
    // Editar otra cosa no lo toca.
    var otra = editar(ana, Map.of("id", meta, "baseRevision", 2, "text", "Leer más"));
    assertThat(leer(otra, "goal.restartedOn")).isEqualTo("2026-02-02");
  }

  @Test
  void rf16_6_noAdmiteNuloFuturoNiAntesDeLaCreacion() throws Exception {
    var fechas = new ArrayList<String>();
    fechas.add(null);
    fechas.add("2026-01-04");
    fechas.add(LocalDate.now(ZoneOffset.ofHours(14)).plusDays(1).toString());
    for (var fecha : fechas) {
      var entrada = new HashMap<String, Object>(Map.of("id", meta, "baseRevision", 1));
      entrada.put("restartedOn", fecha);
      var respuesta = editar(ana, entrada);
      assertThat(leer(respuesta, "errors[0].code")).isEqualTo("VALIDATION");
      assertThat(leer(respuesta, "errors[0].field")).isEqualTo("restartedOn");
    }
  }

  @Test
  void rf01_losDescansosSonDeCadaPersona() throws Exception {
    descansar(ana, LUNES, true);
    var luis = persona();
    assertThat(leer(cambios(luis, 0, 200), "restDays.length()")).isEqualTo(0);
    descansar(luis, LUNES, false);
    assertThat(leer(cambios(ana, 0, 200), "restDays[0].resting")).isEqualTo(true);
    var ajena = marcar(luis, meta, "NONE", true);
    assertThat(leer(ajena, "errors[0].code")).isEqualTo("NOT_FOUND");
    assertThat(ajena).isEqualTo(marcar(luis, UUID.randomUUID().toString(), "NONE", true));
  }

  @Test
  void rf12_2_losDescansosVanEnLasMismasPaginas() throws Exception {
    for (int dia = 6; dia < 10; dia++) {
      descansar(ana, "2026-01-0" + dia, true);
      crear(ana, UUID.randomUUID().toString());
    }
    var vistas = new ArrayList<Integer>();
    int desde = 0;
    boolean hayMas = true;
    while (hayMas) {
      var pagina = cambios(ana, desde, 2);
      List<Integer> revisiones =
          new ArrayList<>(JsonPath.<List<Integer>>read(pagina, "$.data.r.goals[*].revision"));
      revisiones.addAll(JsonPath.<List<Integer>>read(pagina, "$.data.r.restDays[*].revision"));
      assertThat(revisiones).hasSizeLessThanOrEqualTo(2);
      Collections.sort(revisiones);
      vistas.addAll(revisiones);
      desde = (int) leer(pagina, "nextRevision");
      hayMas = (boolean) leer(pagina, "hasMore");
    }
    assertThat(vistas).containsExactly(1, 2, 3, 4, 5, 6, 7, 8, 9);
  }

  @Test
  void rf01_6_borrarLaCuentaBorraSusDescansos() throws Exception {
    descansar(ana, "2026-01-06", true);
    var antes = contar();
    var borrar = "mutation($p: String!) { r: deleteAccount(password: $p) }";
    graphql(ana, borrar, Map.of("p", "una clave larga"));
    assertThat(contar()).isEqualTo(antes - 1);
  }

  private int contar() {
    return jdbc.sql("select count(*) from rest_days").query(Integer.class).single();
  }

  private void crear(String token, String id) throws Exception {
    var entrada =
        Map.<String, Object>of(
            "id", id, "text", "Leer", "days", List.of("MON"), "effectiveFrom", LUNES);
    graphql(token, CREAR, Map.of("op", UUID.randomUUID().toString(), "input", entrada));
  }

  private String editar(String token, Map<String, Object> entrada) throws Exception {
    return graphql(token, EDITAR, Map.of("op", UUID.randomUUID().toString(), "input", entrada));
  }

  /** {@code noPuedo} nulo: no se envía, como hace la app 8. */
  private String marcar(String token, String idMeta, String estado, Boolean noPuedo)
      throws Exception {
    var entrada =
        new HashMap<String, Object>(
            Map.of(
                "id", UUID.randomUUID().toString(),
                "goalId", idMeta,
                "localDate", LUNES,
                "status", estado));
    if (noPuedo != null) {
      entrada.put("skipped", noPuedo);
    }
    return graphql(token, MARCAR, Map.of("op", UUID.randomUUID().toString(), "input", entrada));
  }

  private String descansar(String token, String fecha, boolean descansa) throws Exception {
    return descansar(token, UUID.randomUUID().toString(), fecha, descansa);
  }

  private String descansar(String token, String operacion, String fecha, boolean descansa)
      throws Exception {
    var entrada = Map.of("localDate", fecha, "resting", descansa);
    return graphql(token, DESCANSAR, Map.of("op", operacion, "input", entrada));
  }

  private String cambios(String token, int desde, int cuantos) throws Exception {
    return graphql(token, CAMBIOS, Map.of("desde", desde, "first", cuantos));
  }

  private String persona() throws Exception {
    var cuerpo =
        Map.of(
            "email", "d" + UUID.randomUUID() + "@ejemplo.com",
            "password", "una clave larga",
            "timeZone", "UTC");
    return JsonPath.read(enviar("/auth/register", null, cuerpo), "$.accessToken");
  }

  private String graphql(String token, String consulta, Map<String, Object> variables)
      throws Exception {
    return enviar("/graphql", token, Map.of("query", consulta, "variables", variables));
  }

  private String enviar(String ruta, String token, Map<String, ?> cuerpo) throws Exception {
    var peticion =
        post(ruta)
            .contentType(MediaType.APPLICATION_JSON)
            .content(json.writeValueAsString(cuerpo))
            .with(solicitud -> {
              solicitud.setRemoteAddr("10.9.0.1");
              return solicitud;
            });
    if (token != null) {
      peticion.header("Authorization", "Bearer " + token);
    }
    return mvc.perform(peticion)
        .andReturn()
        .getResponse()
        .getContentAsString(StandardCharsets.UTF_8);
  }

  private static Object leer(String respuesta, String ruta) {
    return JsonPath.read(respuesta, "$.data.r." + ruta);
  }
}

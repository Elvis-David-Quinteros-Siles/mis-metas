package com.mismetas.goal.adapter.in.graphql;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;

import com.jayway.jsonpath.JsonPath;
import com.mismetas.IntegrationTest;
import java.nio.charset.StandardCharsets;
import java.time.DayOfWeek;
import java.time.LocalDate;
import java.time.ZoneOffset;
import java.time.temporal.TemporalAdjusters;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import tools.jackson.databind.json.JsonMapper;

/** RF-27 a RF-29 en la API. */
@IntegrationTest
class RhythmApiTest {

  private static final String CAMPOS =
      """
      goal { revision quitting target durationMinutes ramp { to by since }
        schedules { effectiveFrom days weeklyTimes } } errors { code field }
      """;
  private static final String CREAR =
      """
      mutation($op: ID!, $input: CreateGoalInput!) {
        r: createGoal(operationId: $op, input: $input) { %s } }
      """
          .formatted(CAMPOS);
  private static final String EDITAR =
      """
      mutation($op: ID!, $input: UpdateGoalInput!) {
        r: updateGoal(operationId: $op, input: $input) { %s } }
      """
          .formatted(CAMPOS);
  private static final String CAMBIOS =
      """
      { r: changes(sinceRevision: 0) {
        goals { quitting ramp { to by since } schedules { weeklyTimes } } } }
      """;
  private static final List<String> TODOS =
      List.of("MON", "TUE", "WED", "THU", "FRI", "SAT", "SUN");

  @Autowired MockMvc mvc;
  @Autowired JsonMapper json;

  private final LocalDate hoy = LocalDate.now(ZoneOffset.UTC);
  private final String meta = UUID.randomUUID().toString();
  private String ana;

  @BeforeEach
  void preparar() throws Exception {
    ana = persona();
  }

  @Test
  void rf27_1_unaMetaDeVecesPorSemanaSeGuardaYSeDescarga() throws Exception {
    var creada = crear(Map.of("weeklyTimes", 3));
    assertThat(leer(creada, "goal.schedules[0].weeklyTimes")).isEqualTo(3);
    assertThat(leer(creada, "goal.schedules[0].days")).isEqualTo(TODOS);
    var cambios = graphql(ana, CAMBIOS, Map.of());
    assertThat(leer(cambios, "goals[0].schedules[0].weeklyTimes")).isEqualTo(3);
    assertThat(leer(cambios, "goals[0].quitting")).isEqualTo(false);
  }

  @Test
  void rf27_7_cambiaDesdeElLunesSiguiente() throws Exception {
    crear(Map.of());
    var lunes = hoy.with(TemporalAdjusters.next(DayOfWeek.MONDAY)).toString();
    var cambiada = editar(1, Map.of("days", TODOS, "weeklyTimes", 2, "effectiveFrom", lunes));
    assertThat(leer(cambiada, "goal.schedules[1].effectiveFrom")).isEqualTo(lunes);
    assertThat(leer(cambiada, "goal.schedules[1].weeklyTimes")).isEqualTo(2);
    assertThat(leer(cambiada, "goal.schedules[0].weeklyTimes")).isNull();
  }

  @Test
  void rf27_1_rechazaCombinacionesImposibles() throws Exception {
    assertThat(leer(crear(Map.of("weeklyTimes", 7)), "errors[0].field")).isEqualTo("weeklyTimes");
    assertThat(leer(crear(Map.of("weeklyTimes", 2, "days", List.of("MON"))), "errors[0].field"))
        .isEqualTo("weeklyTimes");
    crear(Map.of());
    assertThat(leer(editar(1, Map.of("weeklyTimes", 2)), "errors[0].field"))
        .isEqualTo("weeklyTimes");
  }

  @Test
  void rf28_4_unHabitoParaDejarNoAdmiteCantidad() throws Exception {
    assertThat(leer(crear(Map.of("quitting", true, "target", 8)), "errors[0].field"))
        .isEqualTo("quitting");
    assertThat(leer(crear(Map.of("quitting", true)), "goal.quitting")).isEqualTo(true);
    assertThat(leer(editar(1, Map.of("durationMinutes", 10)), "errors[0].field"))
        .isEqualTo("quitting");
    var nulo = new HashMap<String, Object>();
    nulo.put("quitting", null);
    assertThat(leer(editar(1, nulo), "errors[0].field")).isEqualTo("quitting");
    assertThat(leer(editar(1, Map.of("quitting", false)), "goal.quitting")).isEqualTo(false);
  }

  @Test
  void rf29_1_laSubidaSeGuardaSeCambiaYSeQuita() throws Exception {
    var creada = crear(Map.of("durationMinutes", 10, "ramp", subida(30, hoy)));
    assertThat(leer(creada, "goal.ramp.to")).isEqualTo(30);
    assertThat(leer(creada, "goal.ramp.since")).isEqualTo(hoy.toString());
    var subida = editar(1, Map.of("durationMinutes", 15, "ramp", subida(30, hoy.plusDays(1))));
    assertThat(leer(subida, "goal.durationMinutes")).isEqualTo(15);
    assertThat(leer(subida, "goal.ramp.by")).isEqualTo(5);
    assertThat(leer(editar(2, Map.of("ramp", subida(30, hoy.plusDays(9)))), "errors[0].field"))
        .isEqualTo("ramp");
    var sinSubida = new HashMap<String, Object>();
    sinSubida.put("ramp", null);
    assertThat(leer(editar(2, sinSubida), "goal.ramp")).isNull();
  }

  private Map<String, Object> subida(int hasta, LocalDate desde) {
    return Map.of("to", hasta, "by", 5, "since", desde.toString());
  }

  private String crear(Map<String, Object> datos) throws Exception {
    var entrada = new HashMap<String, Object>();
    entrada.putAll(Map.of("id", meta, "text", "Correr", "days", TODOS));
    entrada.put("effectiveFrom", hoy.toString());
    entrada.putAll(datos);
    return operar(ana, CREAR, UUID.randomUUID().toString(), entrada);
  }

  private String editar(int revision, Map<String, Object> datos) throws Exception {
    var entrada = new HashMap<String, Object>(datos);
    entrada.putAll(Map.of("id", meta, "baseRevision", revision));
    return operar(ana, EDITAR, UUID.randomUUID().toString(), entrada);
  }

  private String operar(
      String token, String consulta, String operacion, Map<String, Object> entrada)
      throws Exception {
    return graphql(token, consulta, Map.of("op", operacion, "input", entrada));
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
              solicitud.setRemoteAddr("10.9.0.4");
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

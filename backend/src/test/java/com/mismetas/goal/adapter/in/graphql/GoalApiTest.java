package com.mismetas.goal.adapter.in.graphql;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;

import com.jayway.jsonpath.JsonPath;
import com.mismetas.IntegrationTest;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.system.CapturedOutput;
import org.springframework.boot.test.system.OutputCaptureExtension;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;
import tools.jackson.databind.json.JsonMapper;

@IntegrationTest
@ExtendWith(OutputCaptureExtension.class)
class GoalApiTest {

  private static final String CAMPOS =
      """
      { goal { id text dayPart cue why minimalVersion photoId createdOn deletedAt revision
               schedules { effectiveFrom days } }
        errors { code message field } }
      """;
  private static final String CREAR =
      "mutation($op: ID!, $input: CreateGoalInput!) { r: createGoal(operationId: $op, input: $input) "
          + CAMPOS
          + "}";
  private static final String EDITAR =
      "mutation($op: ID!, $input: UpdateGoalInput!) { r: updateGoal(operationId: $op, input: $input) "
          + CAMPOS
          + "}";
  private static final String BORRAR =
      "mutation($op: ID!, $id: ID!) { r: deleteGoal(operationId: $op, id: $id) " + CAMPOS + "}";
  private static final String RECUPERAR =
      "mutation($op: ID!, $id: ID!) { r: restoreGoal(operationId: $op, id: $id) " + CAMPOS + "}";
  private static final String MARCAR =
      """
      mutation($op: ID!, $input: CheckInInput!) {
        r: recordCheckIn(operationId: $op, input: $input) {
          checkIn { id goalId localDate status revision } errors { code message field } } }
      """;
  private static final String CAMBIOS =
      """
      query($desde: Int!) { r: changes(sinceRevision: $desde) {
        goals { id text schedules { days } } checkIns { id goalId status }
        nextRevision hasMore } }
      """;

  @Autowired MockMvc mvc;
  @Autowired JsonMapper json;

  private String ana;
  private final String meta = UUID.randomUUID().toString();

  @BeforeEach
  void registrar() throws Exception {
    ana = persona();
  }

  @Test
  void rf03_creaUnaMetaConTodosSusDatos() throws Exception {
    var respuesta = crear(ana, Map.of("cue", "La cena", "dayPart", "NIGHT"));
    assertThat(leer(respuesta, "errors.length()")).isEqualTo(0);
    assertThat(leer(respuesta, "goal.id")).isEqualTo(meta);
    assertThat(leer(respuesta, "goal.text")).isEqualTo("Leer");
    assertThat(leer(respuesta, "goal.dayPart")).isEqualTo("NIGHT");
    assertThat(leer(respuesta, "goal.cue")).isEqualTo("La cena");
    assertThat(leer(respuesta, "goal.why")).isNull();
    assertThat(leer(respuesta, "goal.createdOn")).isEqualTo("2026-01-05");
    assertThat(leer(respuesta, "goal.deletedAt")).isNull();
    assertThat(leer(respuesta, "goal.revision")).isEqualTo(1);
    assertThat(leer(respuesta, "goal.schedules[0].effectiveFrom")).isEqualTo("2026-01-05");
    assertThat(leer(respuesta, "goal.schedules[0].days")).isEqualTo(List.of("MON", "FRI"));
  }

  @Test
  void rf03_3_sinMomentoEsCualquiera() throws Exception {
    assertThat(leer(crear(ana, Map.of()), "goal.dayPart")).isEqualTo("ANYTIME");
  }

  @Test
  void rf03_1_unDatoNoValidoDiceQueCampoEs() throws Exception {
    var respuesta = crear(ana, Map.of("text", "a".repeat(121)));
    assertThat(leer(respuesta, "goal")).isNull();
    assertThat(leer(respuesta, "errors[0].code")).isEqualTo("VALIDATION");
    assertThat(leer(respuesta, "errors[0].field")).isEqualTo("text");
    assertThat(leer(crear(ana, Map.of("days", List.of())), "errors[0].field")).isEqualTo("days");
  }

  @Test
  void rf03_unCampoAusenteNoCambiaYUnoNuloSeBorra() throws Exception {
    crear(ana, Map.of("cue", "La cena", "why", "Me relaja"));
    var entrada = new HashMap<String, Object>(Map.of("id", meta, "baseRevision", 1));
    entrada.put("cue", null);
    var respuesta = enviar(ana, EDITAR, entrada);
    assertThat(leer(respuesta, "goal.cue")).isNull();
    assertThat(leer(respuesta, "goal.why")).isEqualTo("Me relaja");
    assertThat(leer(respuesta, "goal.text")).isEqualTo("Leer");
  }

  @Test
  void rf03_textoMomentoYDiasNoAdmitenNulo() throws Exception {
    crear(ana, Map.of());
    for (var campo : List.of("text", "dayPart", "days")) {
      var entrada = new HashMap<String, Object>(Map.of("id", meta, "baseRevision", 1));
      entrada.put(campo, null);
      var respuesta = enviar(ana, EDITAR, entrada);
      assertThat(leer(respuesta, "errors[0].code")).isEqualTo("VALIDATION");
      assertThat(leer(respuesta, "errors[0].field")).isEqualTo(campo);
    }
  }

  @Test
  void rf03_5_cambiaLosDiasDesdeUnaFecha() throws Exception {
    crear(ana, Map.of());
    var entrada =
        Map.<String, Object>of(
            "id", meta, "baseRevision", 1, "days", List.of("SUN"), "effectiveFrom", "2026-02-01");
    var respuesta = enviar(ana, EDITAR, entrada);
    assertThat(leer(respuesta, "goal.schedules.length()")).isEqualTo(2);
    assertThat(leer(respuesta, "goal.schedules[1].days")).isEqualTo(List.of("SUN"));
  }

  @Test
  void rf12_elConflictoTraeLaMetaActual() throws Exception {
    crear(ana, Map.of());
    enviar(ana, EDITAR, Map.of("id", meta, "baseRevision", 1, "text", "Leer más"));
    var tarde = enviar(ana, EDITAR, Map.of("id", meta, "baseRevision", 1, "text", "Otro"));
    assertThat(leer(tarde, "errors[0].code")).isEqualTo("CONFLICT");
    assertThat(leer(tarde, "goal.text")).isEqualTo("Leer más");
    assertThat(leer(tarde, "goal.revision")).isEqualTo(2);
  }

  @Test
  void rf08_seBorraYSeRecupera() throws Exception {
    crear(ana, Map.of());
    assertThat((String) leer(porId(ana, BORRAR, meta), "goal.deletedAt")).endsWith("Z");
    assertThat(leer(porId(ana, RECUPERAR, meta), "goal.deletedAt")).isNull();
  }

  @Test
  void rf04_2_marcaYEntregaLosCambios() throws Exception {
    crear(ana, Map.of());
    var registro = UUID.randomUUID().toString();
    var respuesta = marcar(ana, registro);
    assertThat(leer(respuesta, "checkIn.id")).isEqualTo(registro);
    assertThat(leer(respuesta, "checkIn.localDate")).isEqualTo("2026-01-05");
    assertThat(leer(respuesta, "checkIn.status")).isEqualTo("DONE");

    var cambios = cambios(ana);
    assertThat(leer(cambios, "goals[0].id")).isEqualTo(meta);
    assertThat(leer(cambios, "goals[0].schedules[0].days")).isEqualTo(List.of("MON", "FRI"));
    assertThat(leer(cambios, "checkIns[0].id")).isEqualTo(registro);
    assertThat(leer(cambios, "nextRevision")).isEqualTo(2);
    assertThat(leer(cambios, "hasMore")).isEqualTo(false);
  }

  @Test
  void rf01_loAjenoRespondeExactamenteIgualQueLoInexistente() throws Exception {
    crear(ana, Map.of());
    var luis = persona();
    var inexistente = UUID.randomUUID().toString();
    for (var operacion : List.of(BORRAR, RECUPERAR)) {
      assertThat(porId(luis, operacion, meta)).isEqualTo(porId(luis, operacion, inexistente));
    }
    var ajena = enviar(luis, EDITAR, Map.of("id", meta, "baseRevision", 1, "text", "x"));
    assertThat(ajena).isEqualTo(enviar(luis, EDITAR, Map.of("id", inexistente, "baseRevision", 1)));
    assertThat(leer(ajena, "errors[0].code")).isEqualTo("NOT_FOUND");
    assertThat(leer(marcar(luis, UUID.randomUUID().toString()), "errors[0].code"))
        .isEqualTo("NOT_FOUND");
    assertThat(leer(cambios(luis), "goals.length()")).isEqualTo(0);
    assertThat(leer(cambios(ana), "goals[0].text")).isEqualTo("Leer");
  }

  @Test
  void rf01_sinTokenNoHayRespuesta() throws Exception {
    var estado =
        mvc.perform(
                post("/graphql")
                    .contentType(MediaType.APPLICATION_JSON)
                    .content("{\"query\":\"{ changes(sinceRevision: 0) { hasMore } }\"}"))
            .andReturn()
            .getResponse()
            .getStatus();
    assertThat(estado).isEqualTo(401);
  }

  @Test
  void rnf05_unIdMalFormadoEsUnErrorDePeticion() throws Exception {
    var respuesta = porId(ana, BORRAR, "no-es-un-id");
    assertThat(JsonPath.<String>read(respuesta, "$.errors[0].extensions.classification"))
        .isEqualTo("BAD_REQUEST");
  }

  @Test
  void rnf05_losTextosNoLleganALosRegistros(CapturedOutput salida) throws Exception {
    crear(ana, Map.of("text", "texto-privado", "why", "porque-privado"));
    crear(ana, Map.of("text", "texto-privado", "days", List.of()));
    enviar(ana, EDITAR, Map.of("id", "mal", "baseRevision", 1, "text", "texto-privado"));
    assertThat(salida.getAll()).doesNotContain("texto-privado", "porque-privado");
  }

  private String crear(String token, Map<String, Object> extra) throws Exception {
    var entrada = new HashMap<String, Object>();
    entrada.put("id", meta);
    entrada.put("text", "Leer");
    entrada.put("days", List.of("FRI", "MON"));
    entrada.put("effectiveFrom", "2026-01-05");
    entrada.putAll(extra);
    return enviar(token, CREAR, entrada);
  }

  private String marcar(String token, String registro) throws Exception {
    return enviar(
        token,
        MARCAR,
        Map.of("id", registro, "goalId", meta, "localDate", "2026-01-05", "status", "DONE"));
  }

  private String cambios(String token) throws Exception {
    return graphql(token, CAMBIOS, Map.of("desde", 0));
  }

  private String porId(String token, String consulta, String id) throws Exception {
    return graphql(token, consulta, Map.of("op", UUID.randomUUID().toString(), "id", id));
  }

  private String enviar(String token, String consulta, Map<String, Object> entrada)
      throws Exception {
    return graphql(token, consulta, Map.of("op", UUID.randomUUID().toString(), "input", entrada));
  }

  private String graphql(String token, String consulta, Map<String, Object> variables)
      throws Exception {
    var cuerpo = json.writeValueAsString(Map.of("query", consulta, "variables", variables));
    return enviar(post("/graphql").header("Authorization", "Bearer " + token), cuerpo);
  }

  private String persona() throws Exception {
    var cuerpo =
        "{\"email\":\"g%s@ejemplo.com\",\"password\":\"una clave larga\",\"timeZone\":\"UTC\"}"
            .formatted(UUID.randomUUID());
    return JsonPath.read(enviar(post("/auth/register"), cuerpo), "$.accessToken");
  }

  private String enviar(MockHttpServletRequestBuilder ruta, String cuerpo) throws Exception {
    return mvc.perform(
            ruta.contentType(MediaType.APPLICATION_JSON)
                .content(cuerpo)
                .with(solicitud -> {
                  solicitud.setRemoteAddr("10.3.0.1");
                  return solicitud;
                }))
        .andReturn()
        .getResponse()
        .getContentAsString(java.nio.charset.StandardCharsets.UTF_8);
  }

  private static Object leer(String respuesta, String ruta) {
    return JsonPath.read(respuesta, "$.data.r." + ruta);
  }
}

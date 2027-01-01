package com.mismetas.planner;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;

import com.jayway.jsonpath.JsonPath;
import com.mismetas.IntegrationTest;
import java.nio.charset.StandardCharsets;
import java.time.LocalDate;
import java.time.ZoneOffset;
import java.util.ArrayList;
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
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.test.web.servlet.MockMvc;
import tools.jackson.databind.json.JsonMapper;

/** RF-30 y RF-31 en la API: metas grandes, pasos, tareas, fechas y lo elegido para un día. */
@IntegrationTest
@ExtendWith(OutputCaptureExtension.class)
class PlannerApiTest {

  private static final String META =
      """
      mutation($op: ID!, $input: ProjectInput!) { r: saveProject(operationId: $op, input: $input) {
        project { id name why areaId dueOn finishedOn removed } errors { code field } } }
      """;
  private static final String PASO =
      """
      mutation($op: ID!, $input: ProjectStepInput!) { r: saveProjectStep(operationId: $op, input: $input) {
        step { id projectId text position plannedOn doneOn removed } errors { code field } } }
      """;
  private static final String TAREA =
      """
      mutation($op: ID!, $input: TaskInput!) { r: saveTask(operationId: $op, input: $input) {
        task { id text plannedOn doneOn removed } errors { code field } } }
      """;
  private static final String FECHA =
      """
      mutation($op: ID!, $input: SpecialDateInput!) { r: saveSpecialDate(operationId: $op, input: $input) {
        specialDate { id name date yearly remindBefore removed } errors { code field } } }
      """;
  private static final String ELEGIR =
      """
      mutation($op: ID!, $input: DayFocusInput!) { r: setDayFocus(operationId: $op, input: $input) {
        dayFocus { localDate itemIds } errors { code field } } }
      """;
  private static final String CAMBIOS =
      """
      query($since: Int!, $first: Int!) { r: changes(sinceRevision: $since, first: $first) {
        projects { id name why areaId dueOn finishedOn removed revision }
        projectSteps { id projectId text position plannedOn doneOn removed revision }
        tasks { id text plannedOn doneOn removed revision }
        specialDates { id name date yearly remindBefore removed revision }
        dayFocus { localDate itemIds revision } nextRevision hasMore } }
      """;

  @Autowired MockMvc mvc;
  @Autowired JsonMapper json;
  @Autowired JdbcClient jdbc;

  private String ana;

  @BeforeEach
  void preparar() throws Exception {
    ana = persona();
  }

  @Test
  void rf30_1_unaMetaGrandeConSusPasos() throws Exception {
    var meta = nuevoId();
    operar(
        ana,
        META,
        de("id", meta, "name", " Mudarme ", "why", " ", "areaId", area(1), "dueOn", "2027-03-01"));
    paso(ana, meta, nuevoId(), "Embalar", 2048);
    paso(ana, meta, nuevoId(), "Buscar piso", -1024);
    var todo = cambios(ana);
    assertThat(leer(todo, "projects[0].name")).isEqualTo("Mudarme");
    assertThat(leer(todo, "projects[0].why")).isNull();
    assertThat(leer(todo, "projects[0].areaId")).isEqualTo(area(1));
    assertThat(leer(todo, "projects[0].dueOn")).isEqualTo("2027-03-01");
    assertThat(leer(todo, "projects[0].finishedOn")).isNull();
    assertThat(leer(todo, "projectSteps[*].position")).isEqualTo(List.of(2048, -1024));
    assertThat(leer(todo, "projectSteps[0].projectId")).isEqualTo(meta);
  }

  @Test
  void s133_quitarUnaMetaGrandeQuitaSusPasosYNoTieneVueltaAtras() throws Exception {
    var meta = metaGrande(ana);
    var paso = nuevoId();
    paso(ana, meta, paso, "Embalar", 1);
    paso(ana, meta, nuevoId(), "Buscar piso", 2);
    int antes = (int) leer(cambios(ana), "nextRevision");
    operar(ana, META, de("id", meta, "name", "", "removed", true));
    // Cada paso llega a los demás teléfonos, aunque la página se corte.
    var vistos = new ArrayList<>();
    boolean hayMas = true;
    while (hayMas) {
      var pagina = cambios(ana, antes, 1);
      vistos.addAll((List<?>) leer(pagina, "projectSteps[*].removed"));
      antes = (int) leer(pagina, "nextRevision");
      hayMas = (boolean) leer(pagina, "hasMore");
    }
    assertThat(vistos).isEqualTo(List.of(true, true));
    var todo = cambios(ana);
    assertThat(leer(todo, "projects[0].name")).isEqualTo("");
    assertThat(leer(todo, "projectSteps[*].text")).isEqualTo(List.of("", ""));
    // Lo que otro teléfono envíe después no la devuelve.
    var tarde = operar(ana, META, de("id", meta, "name", "Mudarme"));
    assertThat(leer(tarde, "project.removed")).isEqualTo(true);
    assertThat(leer(tarde, "errors.length()")).isEqualTo(0);
    assertThat(leer(paso(ana, meta, paso, "Embalar", 1), "errors[0].code")).isEqualTo("NOT_FOUND");
    assertThat(cambios(ana)).isEqualTo(todo);
  }

  @Test
  void rf31_1_unaTareaConFechaYSinFecha() throws Exception {
    var tarea = nuevoId();
    operar(ana, TAREA, de("id", tarea, "text", "Pagar la luz", "plannedOn", "2026-01-05"));
    operar(ana, TAREA, de("id", tarea, "text", "Pagar la luz", "doneOn", "2026-01-06"));
    var todo = cambios(ana);
    assertThat(leer(todo, "tasks.length()")).isEqualTo(1);
    // Viaja el estado completo: la fecha se quitó.
    assertThat(leer(todo, "tasks[0].plannedOn")).isNull();
    assertThat(leer(todo, "tasks[0].doneOn")).isEqualTo("2026-01-06");
  }

  @Test
  void rf31_4_unaFechaEspecial() throws Exception {
    var fecha = nuevoId();
    var mama = de("id", fecha, "name", "Mamá", "date", "1960-02-29", "yearly", true);
    mama.put("remindBefore", 7);
    operar(ana, FECHA, mama);
    assertThat(leer(cambios(ana), "specialDates[0].date")).isEqualTo("1960-02-29");
    assertThat(leer(cambios(ana), "specialDates[0].remindBefore")).isEqualTo(7);
    mama.put("remindBefore", null);
    operar(ana, FECHA, mama);
    assertThat(leer(cambios(ana), "specialDates[0].remindBefore")).isNull();
  }

  @Test
  void rf31_6_loElegidoParaUnDiaConservaSuOrden() throws Exception {
    var ids = List.of(nuevoId(), nuevoId(), nuevoId());
    operar(ana, ELEGIR, de("localDate", "2026-01-05", "itemIds", ids));
    assertThat(leer(cambios(ana), "dayFocus[0].itemIds")).isEqualTo(ids);
    operar(ana, ELEGIR, de("localDate", "2026-01-05", "itemIds", List.of()));
    assertThat(leer(cambios(ana), "dayFocus.length()")).isEqualTo(1);
    assertThat(leer(cambios(ana), "dayFocus[0].itemIds")).isEqualTo(List.of());
  }

  @Test
  void rf31_losDatosTienenLimites() throws Exception {
    var meta = metaGrande(ana);
    var maniana = LocalDate.now(ZoneOffset.UTC).plusDays(2).toString();
    var largo = "a".repeat(121);
    rechaza(META, de("id", nuevoId(), "name", " "), "name");
    rechaza(META, de("id", nuevoId(), "name", largo), "name");
    rechaza(META, de("id", nuevoId(), "name", "a", "why", "a".repeat(301)), "why");
    rechaza(META, de("id", nuevoId(), "name", "a", "areaId", nuevoId()), "areaId");
    rechaza(META, de("id", nuevoId(), "name", "a", "dueOn", "9999-12-31"), "dueOn");
    rechaza(META, de("id", nuevoId(), "name", "a", "finishedOn", maniana), "finishedOn");
    var paso = de("id", nuevoId(), "projectId", meta, "text", "", "position", 1);
    rechaza(PASO, paso, "text");
    paso.put("text", "a");
    paso.put("doneOn", maniana);
    rechaza(PASO, paso, "doneOn");
    rechaza(TAREA, de("id", nuevoId(), "text", largo), "text");
    rechaza(TAREA, de("id", nuevoId(), "text", "a", "doneOn", maniana), "doneOn");
    rechaza(TAREA, de("id", nuevoId(), "text", "a", "plannedOn", "0001-01-01"), "plannedOn");
    var fecha = de("id", nuevoId(), "name", "a".repeat(61), "date", "2026-01-05", "yearly", false);
    rechaza(FECHA, fecha, "name");
    fecha.put("name", "a");
    fecha.put("remindBefore", 2);
    rechaza(FECHA, fecha, "remindBefore");
    var uno = nuevoId();
    var cuatro = List.of(nuevoId(), nuevoId(), nuevoId(), nuevoId());
    rechaza(ELEGIR, de("localDate", "2026-01-05", "itemIds", cuatro), "itemIds");
    rechaza(ELEGIR, de("localDate", "2026-01-05", "itemIds", List.of(uno, uno)), "itemIds");
  }

  @Test
  void rf30_unPasoNoCambiaDeMetaGrande() throws Exception {
    var paso = nuevoId();
    paso(ana, metaGrande(ana), paso, "Embalar", 1);
    assertThat(leer(paso(ana, metaGrande(ana), paso, "Embalar", 1), "errors[0].field"))
        .isEqualTo("projectId");
  }

  @Test
  void rf01_loAjenoRespondeComoLoInexistente() throws Exception {
    var luis = persona();
    var meta = metaGrande(ana);
    var paso = nuevoId();
    paso(ana, meta, paso, "Embalar", 1);
    var ajeno = paso(luis, meta, nuevoId(), "Mirar", 1);
    assertThat(leer(ajeno, "errors[0].code")).isEqualTo("NOT_FOUND");
    assertThat(ajeno).isEqualTo(paso(luis, nuevoId(), nuevoId(), "Mirar", 1));
    // Con los mismos ids, cada persona tiene lo suyo.
    var tarea = nuevoId();
    for (var token : List.of(ana, luis)) {
      operar(token, TAREA, de("id", tarea, "text", token.equals(ana) ? "De Ana" : "De Luis"));
    }
    operar(luis, META, de("id", meta, "name", "", "removed", true));
    assertThat(leer(cambios(ana), "tasks[0].text")).isEqualTo("De Ana");
    assertThat(leer(cambios(ana), "projects[0].name")).isEqualTo("Mudarme");
    assertThat(leer(cambios(ana), "projectSteps[0].text")).isEqualTo("Embalar");
    assertThat(leer(cambios(luis), "projectSteps.length()")).isEqualTo(0);
  }

  @Test
  void rf12_1_repetirLaOperacionNoRepiteElCambio() throws Exception {
    var meta = metaGrande(ana);
    var dia = de("localDate", "2026-01-05", "itemIds", List.of());
    var casos =
        Map.of(
            META, de("id", meta, "name", "Mudarme"),
            PASO, de("id", nuevoId(), "projectId", meta, "text", "a", "position", 1),
            TAREA, de("id", nuevoId(), "text", "a"),
            FECHA, de("id", nuevoId(), "name", "a", "date", "2026-01-05", "yearly", true),
            ELEGIR, dia);
    for (var caso : casos.entrySet()) {
      var operacion = nuevoId();
      var primera = operar(ana, caso.getKey(), operacion, caso.getValue());
      assertThat(leer(primera, "errors.length()")).isEqualTo(0);
      var antes = cambios(ana);
      assertThat(operar(ana, caso.getKey(), operacion, caso.getValue())).isEqualTo(primera);
      assertThat(cambios(ana)).isEqualTo(antes);
      // La misma operación no sirve para otra cosa.
      var otra = new HashMap<>(caso.getValue());
      otra.computeIfPresent("id", (campo, id) -> nuevoId());
      otra.computeIfPresent("localDate", (campo, fecha) -> "2026-01-06");
      assertThat(leer(operar(ana, caso.getKey(), operacion, otra), "errors[0].field"))
          .isEqualTo("operationId");
    }
  }

  @Test
  void s111_alQuitarSeVacianLosTextos() throws Exception {
    var meta = metaGrande(ana);
    var paso = nuevoId();
    paso(ana, meta, paso, "Zanahoria", 1);
    var quitado = de("id", paso, "projectId", meta, "text", "Zanahoria", "position", 1);
    quitado.put("removed", true);
    operar(ana, PASO, quitado);
    operar(ana, TAREA, de("id", nuevoId(), "text", "Zanahoria", "removed", true));
    var fecha = de("id", nuevoId(), "name", "Zanahoria", "date", "2026-01-05", "yearly", true);
    fecha.put("removed", true);
    operar(ana, FECHA, fecha);
    var todo = cambios(ana);
    assertThat(todo).doesNotContain("Zanahoria");
    for (var lista : List.of("projectSteps", "tasks", "specialDates")) {
      assertThat(leer(todo, lista + "[0].removed")).as(lista).isEqualTo(true);
    }
  }

  @Test
  void rnf15_losTextosNoAparecenEnLosRegistros(CapturedOutput salida) throws Exception {
    for (var texto : List.of("Zanahoria", "Zanahoria".repeat(40))) {
      var meta = metaGrande(ana);
      operar(ana, META, de("id", meta, "name", texto, "why", texto));
      paso(ana, meta, nuevoId(), texto, 1);
      operar(ana, TAREA, de("id", nuevoId(), "text", texto));
      operar(ana, FECHA, de("id", nuevoId(), "name", texto, "date", "2026-01-05", "yearly", true));
    }
    assertThat(salida.getAll()).doesNotContain("Zanahoria");
  }

  @Test
  void rf01_6_borrarLaCuentaBorraTodo() throws Exception {
    var meta = metaGrande(ana);
    var paso = nuevoId();
    paso(ana, meta, paso, "Embalar", 1);
    operar(ana, TAREA, de("id", paso, "text", "a"));
    operar(ana, FECHA, de("id", paso, "name", "a", "date", "2026-01-05", "yearly", true));
    graphql(
        ana,
        "mutation($p: String!) { r: deleteAccount(password: $p) }",
        Map.of("p", "una clave larga"));
    for (var tabla : List.of("projects", "project_steps", "tasks", "special_dates")) {
      var quedan =
          jdbc.sql("select count(*) from " + tabla + " where id in (?::uuid, ?::uuid)")
              .params(meta, paso);
      assertThat(quedan.query(Integer.class).single()).as(tabla).isZero();
    }
  }

  private void rechaza(String consulta, Map<String, Object> entrada, String campo)
      throws Exception {
    assertThat(leer(operar(ana, consulta, entrada), "errors[0].field")).isEqualTo(campo);
  }

  private static String nuevoId() {
    return UUID.randomUUID().toString();
  }

  private static String area(int numero) {
    return "00000000-0000-7000-8000-00000000000" + numero;
  }

  /** Como {@code Map.of}, pero se puede cambiar y admite nulos. */
  private static Map<String, Object> de(Object... pares) {
    var mapa = new HashMap<String, Object>();
    for (int i = 0; i < pares.length; i += 2) {
      mapa.put((String) pares[i], pares[i + 1]);
    }
    return mapa;
  }

  private String metaGrande(String token) throws Exception {
    var id = nuevoId();
    operar(token, META, de("id", id, "name", "Mudarme"));
    return id;
  }

  private String paso(String token, String meta, String id, String texto, int lugar)
      throws Exception {
    return operar(token, PASO, de("id", id, "projectId", meta, "text", texto, "position", lugar));
  }

  private String operar(String token, String consulta, Map<String, Object> entrada)
      throws Exception {
    return operar(token, consulta, nuevoId(), entrada);
  }

  private String operar(
      String token, String consulta, String operacion, Map<String, Object> entrada)
      throws Exception {
    return graphql(token, consulta, Map.of("op", operacion, "input", entrada));
  }

  private String cambios(String token) throws Exception {
    return cambios(token, 0, 200);
  }

  private String cambios(String token, int desde, int cuantos) throws Exception {
    return graphql(token, CAMBIOS, Map.of("since", desde, "first", cuantos));
  }

  private String persona() throws Exception {
    var cuerpo =
        Map.of(
            "email", "p" + UUID.randomUUID() + "@ejemplo.com",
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
              solicitud.setRemoteAddr("10.9.0.5");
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

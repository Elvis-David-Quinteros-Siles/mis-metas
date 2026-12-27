package com.mismetas;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;

import com.jayway.jsonpath.JsonPath;
import graphql.language.EnumTypeDefinition;
import graphql.language.EnumValueDefinition;
import graphql.schema.idl.SchemaParser;
import java.nio.charset.StandardCharsets;
import java.util.Arrays;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.core.io.ClassPathResource;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import tools.jackson.databind.json.JsonMapper;

/**
 * La app 8 (0.1.0) sigue instalada en los teléfonos: sus operaciones exactas están en {@code
 * app-8.json}, que no se edita. Un valor nuevo en un tipo que ya conoce la dejaría sin sincronizar.
 */
@IntegrationTest
class CompatibilidadApp8Test {

  private static final String LUNES = "2026-01-05";

  @Autowired MockMvc mvc;
  @Autowired JsonMapper json;

  private Map<String, String> operaciones;
  private String token;
  private final String meta = UUID.randomUUID().toString();

  @BeforeEach
  void preparar() throws Exception {
    operaciones =
        JsonPath.read(
            new ClassPathResource("app-8.json").getContentAsString(StandardCharsets.UTF_8), "$");
    var cuerpo =
        Map.of(
            "email",
            "v8" + UUID.randomUUID() + "@ejemplo.com",
            "password",
            "una clave larga",
            "timeZone",
            "America/La_Paz");
    token = JsonPath.read(peticion("/auth/register", cuerpo), "$.accessToken");
  }

  @Test
  void rnf10_losTiposQueConoceNoCrecen() throws Exception {
    var esquema =
        new SchemaParser()
            .parse(
                new ClassPathResource("graphql/schema.graphqls")
                    .getContentAsString(StandardCharsets.UTF_8));
    var conocidos =
        Map.of(
            "DayPart", "MORNING AFTERNOON NIGHT ANYTIME",
            "Weekday", "MON TUE WED THU FRI SAT SUN",
            "CheckInStatus", "DONE MINIMAL NONE",
            "ErrorCode", "VALIDATION NOT_FOUND CONFLICT AI_LIMIT AI_UNAVAILABLE");
    conocidos.forEach((tipo, valores) ->
        assertThat(esquema.getTypeOrNull(tipo, EnumTypeDefinition.class).getEnumValueDefinitions())
            .as(tipo)
            .extracting(EnumValueDefinition::getName)
            .containsExactlyInAnyOrderElementsOf(Arrays.asList(valores.split(" "))));
  }

  @Test
  void rnf10_todasSusOperacionesFuncionan() throws Exception {
    crear();
    var editar = new HashMap<String, Object>(Map.of("id", meta, "baseRevision", 1));
    editar.put("text", "Leer 10 páginas");
    editar.put("days", List.of("MON", "WED"));
    editar.put("effectiveFrom", LUNES);
    editar.put("cue", null);
    assertThat(leer(operar("updateGoal", editar), "updateGoal.goal.text"))
        .isEqualTo("Leer 10 páginas");
    assertThat(leer(marcar("DONE"), "recordCheckIn.checkIn.status")).isEqualTo("DONE");
    assertThat(leer(porId("deleteGoal"), "deleteGoal.goal.deletedAt")).isNotNull();
    assertThat(leer(porId("restoreGoal"), "restoreGoal.goal.deletedAt")).isNull();
    var avisos =
        Map.<String, Object>of(
            "morningTime",
            "07:40",
            "morningEnabled",
            true,
            "eveningTime",
            "21:00",
            "eveningEnabled",
            false);
    operar("updateReminders", avisos);
    enviar("updateTimeZone", Map.of("timeZone", "America/Lima"));
    enviar("suggestGoals", Map.of("input", Map.of("wish", "Leer más", "availableAt", "NIGHT")));
    enviar("improveGoal", Map.of("input", Map.of("text", "Leer")));

    var cambios = cambios();
    assertThat(leer(cambios, "changes.goals[0].id")).isEqualTo(meta);
    assertThat(leer(cambios, "changes.checkIns[0].status")).isEqualTo("DONE");
    assertThat(leer(cambios, "changes.reminders.morningTime")).asString().startsWith("07:40");
    assertThat(leer(cambios, "changes.hasMore")).isEqualTo(false);
    assertThat(
            leer(enviar("deleteAccount", Map.of("password", "una clave larga")), "deleteAccount"))
        .isEqualTo(true);
  }

  @Test
  void rnf10_noBorraLoQueNoConoce() throws Exception {
    crear();
    peticion(
        "/graphql",
        mutacion(
            "updateGoal",
            "UpdateGoalInput",
            Map.of("id", meta, "baseRevision", 1, "restartedOn", LUNES)));
    peticion(
        "/graphql",
        mutacion("setRestDay", "RestDayInput", Map.of("localDate", LUNES, "resting", true)));
    var omitir =
        Map.of(
            "id",
            UUID.randomUUID().toString(),
            "goalId",
            meta,
            "localDate",
            LUNES,
            "status",
            "NONE",
            "skipped",
            true);
    peticion("/graphql", mutacion("recordCheckIn", "CheckInInput", omitir));

    // Ve «Hoy no puedo» como un día sin marcar (S-73).
    assertThat(leer(cambios(), "changes.checkIns[0].status")).isEqualTo("NONE");
    operar("updateGoal", Map.of("id", meta, "baseRevision", 2, "text", "Leer más"));
    porId("deleteGoal");
    porId("restoreGoal");
    var todo =
        peticion(
            "/graphql",
            Map.of(
                "query",
                "{ changes(sinceRevision: 0) { goals { text restartedOn } restDays { resting } } }"));
    assertThat(leer(todo, "changes.goals[0].text")).isEqualTo("Leer más");
    assertThat(leer(todo, "changes.goals[0].restartedOn")).isEqualTo(LUNES);
    assertThat(leer(todo, "changes.restDays[0].resting")).isEqualTo(true);
  }

  private static Map<String, Object> mutacion(String nombre, String tipo, Map<String, ?> entrada) {
    var consulta =
        "mutation($op: ID!, $input: %s!) { %s(operationId: $op, input: $input) { errors { code } } }"
            .formatted(tipo, nombre);
    return Map.of(
        "query",
        consulta,
        "variables",
        Map.of("op", UUID.randomUUID().toString(), "input", entrada));
  }

  private String crear() throws Exception {
    var entrada = new HashMap<String, Object>(Map.of("id", meta, "text", "Leer"));
    entrada.put("days", List.of("MON", "FRI"));
    entrada.put("effectiveFrom", LUNES);
    entrada.put("dayPart", "NIGHT");
    entrada.put("cue", "La cena");
    entrada.put("why", null);
    entrada.put("minimalVersion", "Una página");
    return operar("createGoal", entrada);
  }

  private String marcar(String estado) throws Exception {
    return operar(
        "recordCheckIn",
        Map.of(
            "id", UUID.randomUUID().toString(),
            "goalId", meta,
            "localDate", LUNES,
            "status", estado));
  }

  private String cambios() throws Exception {
    return enviar("changes", Map.of("since", 0));
  }

  private String porId(String operacion) throws Exception {
    return enviar(operacion, Map.of("operationId", UUID.randomUUID().toString(), "id", meta));
  }

  private String operar(String operacion, Map<String, Object> entrada) throws Exception {
    var respuesta =
        enviar(operacion, Map.of("operationId", UUID.randomUUID().toString(), "input", entrada));
    assertThat(leer(respuesta, operacion + ".errors.length()")).isEqualTo(0);
    return respuesta;
  }

  /** La app 8 se detiene si la respuesta trae {@code errors}. */
  private String enviar(String operacion, Map<String, Object> variables) throws Exception {
    var cuerpo = Map.of("query", operaciones.get(operacion), "variables", variables);
    var respuesta = peticion("/graphql", cuerpo);
    assertThat(JsonPath.<Map<String, Object>>read(respuesta, "$"))
        .as(operacion + ": " + respuesta)
        .doesNotContainKey("errors");
    return respuesta;
  }

  private String peticion(String ruta, Map<String, ?> cuerpo) throws Exception {
    var peticion =
        post(ruta).contentType(MediaType.APPLICATION_JSON).content(json.writeValueAsString(cuerpo));
    if (token != null) {
      peticion.header("Authorization", "Bearer " + token);
    }
    return mvc.perform(
            peticion.with(solicitud -> {
              solicitud.setRemoteAddr("10.8.0.8");
              return solicitud;
            }))
        .andReturn()
        .getResponse()
        .getContentAsString(StandardCharsets.UTF_8);
  }

  private static Object leer(String respuesta, String ruta) {
    return JsonPath.read(respuesta, "$.data." + ruta);
  }
}

package com.mismetas.ai;

import static org.assertj.core.api.Assertions.assertThat;

import com.jayway.jsonpath.JsonPath;
import com.mismetas.IntegrationTest;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.Callable;
import java.util.concurrent.Executors;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.system.CapturedOutput;
import org.springframework.boot.test.system.OutputCaptureExtension;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;
import org.springframework.test.web.servlet.request.MockMvcRequestBuilders;
import tools.jackson.databind.json.JsonMapper;

/** Con el adaptador falso: aquí nunca se llama a la IA de verdad. */
@IntegrationTest
@ExtendWith(OutputCaptureExtension.class)
class CoachApiTest {

  private static final String RESPUESTA =
      " { suggestions { text days dayPart cue minimalVersion } remainingToday"
          + " errors { code message field } supportMessage } }";
  private static final String PROPONER =
      "mutation($input: SuggestGoalsInput!) { r: suggestGoals(input: $input)" + RESPUESTA;
  private static final String MEJORAR =
      "mutation($input: ImproveGoalInput!) { r: improveGoal(input: $input)" + RESPUESTA;

  @Autowired MockMvc mvc;
  @Autowired JsonMapper json;
  @Autowired JdbcTemplate base;

  private String ana;

  @BeforeEach
  void registrar() throws Exception {
    ana = persona();
  }

  @Test
  void rf09_1_unDeseoDaDeUnaATresMetasCompletas() throws Exception {
    var respuesta =
        pedir(
            ana,
            PROPONER,
            Map.of("wish", "Aprender inglés", "why", "Viajar", "availableAt", "MORNING"));
    assertThat((int) leer(respuesta, "suggestions.length()")).isBetween(1, 3);
    assertThat(leer(respuesta, "suggestions[0].dayPart")).isEqualTo("MORNING");
    assertThat(leer(respuesta, "suggestions[0].days"))
        .isEqualTo(List.of("MON", "TUE", "WED", "THU", "FRI", "SAT", "SUN"));
    assertThat(leer(respuesta, "suggestions[1].days")).isEqualTo(List.of("MON", "WED", "FRI"));
    assertThat(leer(respuesta, "suggestions[0].cue")).isNotNull();
    assertThat(leer(respuesta, "suggestions[0].minimalVersion")).isNotNull();
    assertThat(leer(respuesta, "errors.length()")).isEqualTo(0);
    assertThat(leer(respuesta, "supportMessage")).isNull();
    assertThat(leer(respuesta, "remainingToday")).isEqualTo(19);
  }

  @Test
  void rf09_3_proponerNoGuardaNingunaMeta() throws Exception {
    pedir(ana, PROPONER, Map.of("wish", "Aprender inglés"));
    var cambios =
        enviarConsulta(
            ana, "{ r: changes(sinceRevision: 0) { goals { id } nextRevision } }", Map.of());
    assertThat(leer(cambios, "goals.length()")).isEqualTo(0);
  }

  @Test
  void rf10_1_mejorarDaUnaSolaVersion() throws Exception {
    var respuesta = pedir(ana, MEJORAR, Map.of("text", "Leer más"));
    assertThat(leer(respuesta, "suggestions.length()")).isEqualTo(1);
  }

  @Test
  void rf09_5_unDeseoPeligrosoTraeApoyoYNingunaMeta() throws Exception {
    var respuesta = pedir(ana, PROPONER, Map.of("wish", "Quiero dejar de comer"));
    assertThat(leer(respuesta, "suggestions.length()")).isEqualTo(0);
    assertThat(leer(respuesta, "errors.length()")).isEqualTo(0);
    assertThat((String) leer(respuesta, "supportMessage"))
        .contains("alguien de confianza")
        .contains("profesional");
    assertThat(leer(pedir(ana, MEJORAR, Map.of("text", "Dejar de comer")), "supportMessage"))
        .isNotNull();
  }

  @Test
  void s08_unTextoInvalidoNoGastaConsultas() throws Exception {
    var respuesta = pedir(ana, PROPONER, Map.of("wish", "a".repeat(301)));
    assertThat(leer(respuesta, "errors[0].code")).isEqualTo("VALIDATION");
    assertThat(leer(respuesta, "errors[0].field")).isEqualTo("wish");
    assertThat(leer(respuesta, "remainingToday")).isEqualTo(20);
    assertThat(leer(pedir(ana, MEJORAR, Map.of("text", " ")), "errors[0].field")).isEqualTo("text");
  }

  @Test
  void rf10_3_consultasSimultaneasNoPasanDelLimite() throws Exception {
    Callable<String> consulta = () -> pedir(ana, MEJORAR, Map.of("text", "Leer más"));
    List<String> respuestas;
    try (var hilos = Executors.newFixedThreadPool(8)) {
      respuestas =
          hilos.invokeAll(java.util.Collections.nCopies(30, consulta)).stream()
              .map(futuro -> futuro.resultNow())
              .toList();
    }
    var rechazadas =
        respuestas.stream().filter(r -> !leer(r, "errors.length()").equals(0)).toList();
    assertThat(rechazadas)
        .hasSize(10)
        .allSatisfy(r -> {
          assertThat(leer(r, "errors[0].code")).isEqualTo("AI_LIMIT");
          assertThat(leer(r, "suggestions.length()")).isEqualTo(0);
          assertThat(leer(r, "remainingToday")).isEqualTo(0);
        });
  }

  @Test
  void rf10_3_elLimiteEsDeCadaPersona() throws Exception {
    pedir(ana, MEJORAR, Map.of("text", "Leer más"));
    var otra = pedir(persona(), MEJORAR, Map.of("text", "Leer más"));
    assertThat(leer(otra, "remainingToday")).isEqualTo(19);
  }

  @Test
  void rf01_borrarLaCuentaBorraSuUso() throws Exception {
    pedir(ana, MEJORAR, Map.of("text", "Leer más"));
    var id = UUID.fromString(sujeto(ana));
    var contar = "select count(*) from ai_usage where user_id = ?";
    assertThat(base.queryForObject(contar, Integer.class, id)).isEqualTo(1);
    base.update("delete from users where id = ?", id);
    assertThat(base.queryForObject(contar, Integer.class, id)).isZero();
  }

  @Test
  void rnf05_elDeseoNoApareceEnLosRegistros(CapturedOutput salida) throws Exception {
    pedir(ana, PROPONER, Map.of("wish", "Secreto de Ana", "why", "x".repeat(301)));
    pedir(ana, PROPONER, Map.of("wish", "Secreto de Ana"));
    assertThat(salida.getAll()).doesNotContain("Secreto de Ana");
  }

  private String sujeto(String token) {
    var datos = java.util.Base64.getUrlDecoder().decode(token.split("\\.")[1]);
    return JsonPath.read(new String(datos, java.nio.charset.StandardCharsets.UTF_8), "$.sub");
  }

  private String pedir(String token, String consulta, Map<String, ?> datos) throws Exception {
    return enviarConsulta(token, consulta, Map.of("input", new HashMap<>(datos)));
  }

  private String enviarConsulta(String token, String consulta, Map<String, ?> variables)
      throws Exception {
    return enviar(
        MockMvcRequestBuilders.post("/graphql").header("Authorization", "Bearer " + token),
        Map.of("query", consulta, "variables", variables));
  }

  private String persona() throws Exception {
    var datos =
        Map.of(
            "email", "ia" + UUID.randomUUID() + "@ejemplo.com",
            "password", "una clave larga",
            "timeZone", "America/La_Paz");
    return JsonPath.read(
        enviar(MockMvcRequestBuilders.post("/auth/register"), datos), "$.accessToken");
  }

  private String enviar(MockHttpServletRequestBuilder peticion, Object cuerpo) throws Exception {
    var inicio =
        mvc.perform(
                peticion
                    .contentType(MediaType.APPLICATION_JSON)
                    .content(json.writeValueAsString(cuerpo)))
            .andReturn();
    var fin =
        inicio.getRequest().isAsyncStarted()
            ? mvc.perform(MockMvcRequestBuilders.asyncDispatch(inicio)).andReturn()
            : inicio;
    return fin.getResponse().getContentAsString(java.nio.charset.StandardCharsets.UTF_8);
  }

  private static Object leer(String respuesta, String campo) {
    return JsonPath.read(respuesta, "$.data.r." + campo);
  }
}

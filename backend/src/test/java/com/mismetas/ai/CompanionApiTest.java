package com.mismetas.ai;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;

import com.jayway.jsonpath.JsonPath;
import com.mismetas.IntegrationTest;
import java.nio.charset.StandardCharsets;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.Collections;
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
import tools.jackson.databind.json.JsonMapper;

/** RF-23 en la API, con el adaptador falso: aquí nunca se llama a la IA de verdad. */
@IntegrationTest
@ExtendWith(OutputCaptureExtension.class)
class CompanionApiTest {

  private static final String ERRORES = " remainingToday errors { code field } } }";
  private static final String CHAT =
      "mutation($message: String!, $history: [ChatMessageInput!]! = []) {"
          + " r: chat(message: $message, history: $history) { reply supportMessage"
          + " proposals { goalId suggestion { text days dayPart cue minimalVersion } }"
          + ERRORES;
  private static final String RESUMEN = "mutation { r: summarizeWeek { text nextStep" + ERRORES;
  private static final String ORDEN =
      "mutation($minutes: Int!) { r: planDay(minutes: $minutes)"
          + " { steps { goalId useMinimal }"
          + ERRORES;
  private static final String HOY = LocalDate.now(ZoneId.of("America/La_Paz")).toString();

  @Autowired MockMvc mvc;
  @Autowired JsonMapper json;

  private final String leer = UUID.randomUUID().toString();
  private final String correr = UUID.randomUUID().toString();
  private String ana;

  @BeforeEach
  void preparar() throws Exception {
    ana = persona();
    crear(ana, leer, Map.of("text", "Leer", "minimalVersion", "Una página"));
    crear(ana, correr, Map.of("text", "Correr", "important", true));
  }

  @Test
  void rf23_2_conversarRespondeYDiceCuantasQuedan() throws Exception {
    var respuesta =
        consultar(
            ana,
            CHAT,
            Map.of(
                "message",
                "Hola",
                "history",
                List.of(Map.of("author", "COACH", "text", "¿Cómo vas?"))));
    assertThat(leer(respuesta, "reply")).isNotNull();
    assertThat(leer(respuesta, "proposals.length()")).isEqualTo(0);
    assertThat(leer(respuesta, "errors.length()")).isEqualTo(0);
    assertThat(leer(respuesta, "remainingToday")).isEqualTo(9);
    assertThat(leer(consultar(ana, "{ r: me { id } q: coachRemaining }", Map.of()), "id"))
        .isNotNull();
    String quedan = consultar(ana, "{ coachRemaining }", Map.of());
    assertThat(JsonPath.<Integer>read(quedan, "$.data.coachRemaining")).isEqualTo(9);
  }

  @Test
  void rf23_3_proponerNoGuardaNada() throws Exception {
    var antes = cambios(ana);
    var nueva = consultar(ana, CHAT, Map.of("message", "Quiero una meta nueva"));
    assertThat(leer(nueva, "proposals[0].goalId")).isNull();
    assertThat(leer(nueva, "proposals[0].suggestion.text")).isNotNull();
    var cambio = consultar(ana, CHAT, Map.of("message", "Quiero cambiar una"));
    assertThat((String) leer(cambio, "proposals[0].goalId")).isIn(leer, correr);
    assertThat(cambios(ana)).isEqualTo(antes);
  }

  @Test
  void rf23_4_unMensajeDePeligroTraeApoyoYNingunaPropuesta() throws Exception {
    var respuesta = consultar(ana, CHAT, Map.of("message", "Quiero una nueva: dejar de comer"));
    assertThat((String) leer(respuesta, "supportMessage")).contains("alguien de confianza");
    assertThat(leer(respuesta, "reply")).isNull();
    assertThat(leer(respuesta, "proposals.length()")).isEqualTo(0);
  }

  @Test
  void rf23_5_elResumenCuentaLoCumplido() throws Exception {
    marcar(leer);
    var respuesta = consultar(ana, RESUMEN, Map.of());
    assertThat((String) leer(respuesta, "text")).contains("1 veces");
    assertThat(leer(respuesta, "nextStep")).isNotNull();
  }

  @Test
  void rf23_6_elOrdenTraeSoloLasQueFaltanHoy() throws Exception {
    var orden = consultar(ana, ORDEN, Map.of("minutes", 10));
    assertThat(leer(orden, "steps[*].goalId")).isEqualTo(List.of(correr, leer));
    // «Correr» no tiene versión mínima.
    assertThat(leer(orden, "steps[*].useMinimal")).isEqualTo(List.of(false, true));
    marcar(leer);
    assertThat(leer(consultar(ana, ORDEN, Map.of("minutes", 60)), "steps[*].goalId"))
        .isEqualTo(List.of(correr));
    marcar(correr);
    var nada = consultar(ana, ORDEN, Map.of("minutes", 60));
    assertThat(leer(nada, "steps.length()")).isEqualTo(0);
    assertThat(leer(nada, "remainingToday")).isEqualTo(8);
  }

  @Test
  void rf23_6_enUnDescansoNoHayNadaQueOrdenar() throws Exception {
    consultar(
        ana,
        "mutation($o: ID!, $i: RestDayInput!) { r: setRestDay(operationId: $o, input: $i)"
            + " { errors { code } } }",
        Map.of("o", UUID.randomUUID(), "i", Map.of("localDate", HOY, "resting", true)));
    var orden = consultar(ana, ORDEN, Map.of("minutes", 60));
    assertThat(leer(orden, "steps.length()")).isEqualTo(0);
  }

  @Test
  void rnf05_nuncaSeUsanLasMetasDeOtraPersona() throws Exception {
    var otra = persona();
    var orden = consultar(otra, ORDEN, Map.of("minutes", 60));
    assertThat(leer(orden, "steps.length()")).isEqualTo(0);
    var chat = consultar(otra, CHAT, Map.of("message", "Quiero cambiar una"));
    assertThat(leer(chat, "proposals.length()")).isEqualTo(0);
    var resumen = consultar(otra, RESUMEN, Map.of());
    assertThat(leer(resumen, "errors[0].code")).isEqualTo("AI_UNAVAILABLE");
  }

  @Test
  void rf23_6_unaMetaBorradaNoEntraEnElOrden() throws Exception {
    consultar(
        ana,
        "mutation($o: ID!, $id: ID!) { r: deleteGoal(operationId: $o, id: $id)"
            + " { errors { code } } }",
        Map.of("o", UUID.randomUUID(), "id", correr));
    assertThat(leer(consultar(ana, ORDEN, Map.of("minutes", 60)), "steps[*].goalId"))
        .isEqualTo(List.of(leer));
  }

  @Test
  void rf23_2_losDatosInvalidosNoGastanUnaConsulta() throws Exception {
    esInvalido(consultar(ana, CHAT, Map.of("message", "a".repeat(501))), "message");
    esInvalido(consultar(ana, CHAT, Map.of("message", " ")), "message");
    var once = Collections.nCopies(11, Map.of("author", "PERSON", "text", "Hola"));
    esInvalido(consultar(ana, CHAT, Map.of("message", "Hola", "history", once)), "history");
    esInvalido(consultar(ana, ORDEN, Map.of("minutes", 0)), "minutes");
  }

  @Test
  void rf23_7_comparteElLimiteConProponer() throws Exception {
    for (var i = 0; i < 10; i++) {
      consultar(ana, CHAT, Map.of("message", "Hola"));
    }
    var chat = consultar(ana, CHAT, Map.of("message", "Hola"));
    assertThat(leer(chat, "errors[0].code")).isEqualTo("AI_LIMIT");
    assertThat(leer(chat, "reply")).isNull();
    var mejorar =
        consultar(
            ana,
            "mutation { r: improveGoal(input: { text: \"Leer\" }) { errors { code } } }",
            Map.of());
    assertThat(leer(mejorar, "errors[0].code")).isEqualTo("AI_LIMIT");
  }

  @Test
  void rnf05_laConversacionNoApareceEnLosRegistros(CapturedOutput salida) throws Exception {
    consultar(ana, CHAT, Map.of("message", "Secreto de Ana"));
    consultar(ana, CHAT, Map.of("message", "Secreto de Ana" + "a".repeat(500)));
    assertThat(salida.getAll()).doesNotContain("Secreto de Ana");
  }

  @Test
  void rnf12_lasRespuestasDeLaIaNoAparecenEnLosRegistros(CapturedOutput salida) throws Exception {
    var charla = leer(consultar(ana, CHAT, Map.of("message", "Una nueva")), "reply");
    var resumen = consultar(ana, RESUMEN, Map.of());
    consultar(ana, ORDEN, Map.of("minutes", 60));
    assertThat(salida.getAll())
        .doesNotContain((String) charla, "Estirar 5 minutos")
        .doesNotContain((String) leer(resumen, "text"), (String) leer(resumen, "nextStep"));
  }

  private static void esInvalido(String respuesta, String campo) {
    assertThat(leer(respuesta, "errors[0].code")).isEqualTo("VALIDATION");
    assertThat(leer(respuesta, "errors[0].field")).isEqualTo(campo);
    assertThat(leer(respuesta, "remainingToday")).isEqualTo(10);
  }

  private String cambios(String token) throws Exception {
    return consultar(
        token,
        "{ r: changes(sinceRevision: 0) { goals { id text revision } nextRevision } }",
        Map.of());
  }

  private void crear(String token, String id, Map<String, Object> mas) throws Exception {
    var datos =
        new java.util.HashMap<String, Object>(
            Map.of(
                "id",
                id,
                "days",
                List.of("MON", "TUE", "WED", "THU", "FRI", "SAT", "SUN"),
                "dayPart",
                "ANYTIME",
                "effectiveFrom",
                HOY));
    datos.putAll(mas);
    var creada =
        consultar(
            token,
            "mutation($o: ID!, $i: CreateGoalInput!) { r: createGoal(operationId: $o, input: $i)"
                + " { errors { code field } } }",
            Map.of("o", UUID.randomUUID(), "i", datos));
    assertThat(leer(creada, "errors.length()")).isEqualTo(0);
  }

  private void marcar(String meta) throws Exception {
    var registro =
        Map.of("id", UUID.randomUUID(), "goalId", meta, "localDate", HOY, "status", "DONE");
    consultar(
        ana,
        "mutation($o: ID!, $i: CheckInInput!) { r: recordCheckIn(operationId: $o, input: $i)"
            + " { errors { code } } }",
        Map.of("o", UUID.randomUUID(), "i", registro));
  }

  private String persona() throws Exception {
    var datos =
        Map.of(
            "email", "ia" + UUID.randomUUID() + "@ejemplo.com",
            "password", "una clave larga",
            "timeZone", "America/La_Paz");
    return JsonPath.read(enviar("/auth/register", null, datos), "$.accessToken");
  }

  private String consultar(String token, String consulta, Map<String, ?> variables)
      throws Exception {
    return enviar("/graphql", token, Map.of("query", consulta, "variables", variables));
  }

  private String enviar(String ruta, String token, Object cuerpo) throws Exception {
    var peticion =
        post(ruta).contentType(MediaType.APPLICATION_JSON).content(json.writeValueAsString(cuerpo));
    if (token != null) {
      peticion.header("Authorization", "Bearer " + token);
    }
    var inicio = mvc.perform(peticion).andReturn();
    var fin =
        inicio.getRequest().isAsyncStarted()
            ? mvc.perform(
                    org.springframework.test.web.servlet.request.MockMvcRequestBuilders
                        .asyncDispatch(inicio))
                .andReturn()
            : inicio;
    return fin.getResponse().getContentAsString(StandardCharsets.UTF_8);
  }

  private static Object leer(String respuesta, String campo) {
    return JsonPath.read(respuesta, "$.data.r." + campo);
  }
}

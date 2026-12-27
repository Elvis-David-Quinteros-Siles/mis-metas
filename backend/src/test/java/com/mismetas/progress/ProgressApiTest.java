package com.mismetas.progress;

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

/** RF-18.5 y RF-19 en la API: premios y retos. */
@IntegrationTest
@ExtendWith(OutputCaptureExtension.class)
class ProgressApiTest {

  private static final String LUNES = "2026-01-05";
  private static final String CREAR =
      """
      mutation($op: ID!, $input: CreateGoalInput!) { r: createGoal(operationId: $op, input: $input) {
        errors { code } } }
      """;
  private static final String EMPEZAR =
      """
      mutation($op: ID!, $input: StartChallengeInput!) {
        r: startChallenge(operationId: $op, input: $input) {
          challenge { id goalId days startedOn endedOn end revision } errors { code field } } }
      """;
  private static final String TERMINAR =
      """
      mutation($op: ID!, $input: EndChallengeInput!) {
        r: endChallenge(operationId: $op, input: $input) {
          challenge { id endedOn end revision } errors { code field } } }
      """;
  private static final String PREMIAR =
      """
      mutation($op: ID!, $input: RewardInput!) { r: saveReward(operationId: $op, input: $input) {
        reward { id goalId milestone challengeId text enjoyedOn removed revision }
        errors { code field } } }
      """;
  private static final String CAMBIOS =
      """
      query($desde: Int!, $first: Int!) { r: changes(sinceRevision: $desde, first: $first) {
        rewards { id text removed revision } challenges { id end revision }
        nextRevision hasMore } }
      """;

  @Autowired MockMvc mvc;
  @Autowired JsonMapper json;
  @Autowired JdbcClient jdbc;

  private String ana;
  private final String meta = id();

  @BeforeEach
  void preparar() throws Exception {
    ana = persona();
    crear(ana, meta);
  }

  @Test
  void rf19_1_seEmpiezaUnRetoDe21O30Dias() throws Exception {
    var reto = id();
    var respuesta = empezar(ana, reto, meta, 21, LUNES);
    assertThat(leer(respuesta, "errors.length()")).isEqualTo(0);
    assertThat(leer(respuesta, "challenge.id")).isEqualTo(reto);
    assertThat(leer(respuesta, "challenge.days")).isEqualTo(21);
    assertThat(leer(respuesta, "challenge.startedOn")).isEqualTo(LUNES);
    assertThat(leer(respuesta, "challenge.end")).isNull();
    var otra = id();
    crear(ana, otra);
    assertThat(leer(empezar(ana, id(), otra, 30, LUNES), "challenge.days")).isEqualTo(30);
    assertThat(leer(empezar(ana, id(), otra, 22, LUNES), "errors[0].field")).isEqualTo("days");
  }

  @Test
  void rf19_1_noEmpiezaEnElFuturoNiAntesDeLaMeta() throws Exception {
    var lejos = LocalDate.now(ZoneOffset.ofHours(14)).plusDays(1).toString();
    for (var fecha : List.of(lejos, "2026-01-04")) {
      var respuesta = empezar(ana, id(), meta, 21, fecha);
      assertThat(leer(respuesta, "errors[0].code")).isEqualTo("VALIDATION");
      assertThat(leer(respuesta, "errors[0].field")).isEqualTo("startedOn");
    }
  }

  @Test
  void rf19_4_hayUnSoloRetoActivoPorMeta() throws Exception {
    var primero = id();
    empezar(ana, primero, meta, 21, LUNES);
    // S-77: el segundo teléfono recibe el reto que ya estaba.
    var operacion = id();
    var segundo = empezar(ana, operacion, id(), meta, 30, LUNES);
    assertThat(leer(segundo, "challenge.id")).isEqualTo(primero);
    assertThat(leer(segundo, "challenge.days")).isEqualTo(21);
    terminar(ana, primero, "LEFT", "2026-01-06");
    // Repetir esa operación no empieza otro (P-07).
    var repetida = empezar(ana, operacion, id(), meta, 30, LUNES);
    assertThat(leer(repetida, "challenge.id")).isEqualTo(primero);
    assertThat(leer(cambios(ana, 0, 200), "challenges.length()")).isEqualTo(1);
    var otro = id();
    assertThat(leer(empezar(ana, otro, meta, 30, "2026-01-06"), "challenge.id")).isEqualTo(otro);
  }

  @Test
  void rf19_4_sePuedeDejarEnCualquierMomento() throws Exception {
    var reto = id();
    empezar(ana, reto, meta, 21, LUNES);
    var respuesta = terminar(ana, reto, "LEFT", LUNES);
    assertThat(leer(respuesta, "challenge.end")).isEqualTo("LEFT");
    assertThat(leer(respuesta, "challenge.endedOn")).isEqualTo(LUNES);
    assertThat(leer(cambios(ana, 0, 200), "challenges[0].end")).isEqualTo("LEFT");
  }

  @Test
  void s76_unRetoTerminadoNoCambia() throws Exception {
    var reto = id();
    empezar(ana, reto, meta, 21, LUNES);
    terminar(ana, reto, "FINISHED", "2026-02-02");
    var respuesta = terminar(ana, reto, "LEFT", "2026-02-03");
    assertThat(leer(respuesta, "errors.length()")).isEqualTo(0);
    assertThat(leer(respuesta, "challenge.end")).isEqualTo("FINISHED");
    assertThat(leer(respuesta, "challenge.endedOn")).isEqualTo("2026-02-02");
  }

  @Test
  void rf19_5_noTerminaAntesDeEmpezar() throws Exception {
    var reto = id();
    empezar(ana, reto, meta, 21, LUNES);
    var respuesta = terminar(ana, reto, "FINISHED", "2026-01-04");
    assertThat(leer(respuesta, "errors[0].field")).isEqualTo("endedOn");
  }

  @Test
  void rf18_5_unPremioPorLogro() throws Exception {
    var primero = id();
    var respuesta = premiar(ana, premio(primero, meta, 7, null, "  Una tarde de cine "));
    assertThat(leer(respuesta, "reward.text")).isEqualTo("Una tarde de cine");
    assertThat(leer(respuesta, "reward.milestone")).isEqualTo(7);
    // Otro teléfono lo escribió también: gana el último texto y queda un solo premio.
    var segundo = premiar(ana, premio(id(), meta, 7, null, "Un libro"));
    assertThat(leer(segundo, "reward.id")).isEqualTo(primero);
    assertThat(leer(segundo, "reward.text")).isEqualTo("Un libro");
    premiar(ana, premio(id(), meta, 30, null, "Un viaje"));
    assertThat(leer(cambios(ana, 0, 200), "rewards.length()")).isEqualTo(2);
  }

  @Test
  void rf18_5_unPremioParaUnReto() throws Exception {
    var reto = id();
    empezar(ana, reto, meta, 21, LUNES);
    var respuesta = premiar(ana, premio(id(), meta, null, reto, "Un desayuno especial"));
    assertThat(leer(respuesta, "reward.challengeId")).isEqualTo(reto);
    assertThat(leer(respuesta, "reward.milestone")).isNull();
  }

  @Test
  void rf18_5_unPremioEsDeUnLogroODeUnReto() throws Exception {
    var reto = id();
    empezar(ana, reto, meta, 21, LUNES);
    for (var entrada :
        List.of(
            premio(id(), meta, null, null, "x"),
            premio(id(), meta, 7, reto, "x"),
            premio(id(), meta, 8, null, "x"))) {
      var respuesta = premiar(ana, entrada);
      assertThat(leer(respuesta, "errors[0].code")).isEqualTo("VALIDATION");
      assertThat(leer(respuesta, "errors[0].field")).isEqualTo("milestone");
    }
    // El reto tiene que ser de esa misma meta.
    var otra = id();
    crear(ana, otra);
    assertThat(leer(premiar(ana, premio(id(), otra, null, reto, "x")), "errors[0].code"))
        .isEqualTo("NOT_FOUND");
  }

  @Test
  void rf18_5_elTextoTieneLimites() throws Exception {
    for (var texto : List.of("  ", "a".repeat(121))) {
      assertThat(leer(premiar(ana, premio(id(), meta, 7, null, texto)), "errors[0].field"))
          .isEqualTo("text");
    }
  }

  @Test
  void rf18_5_unPremioSeDisfrutaYSeQuita() throws Exception {
    var premio = premio(id(), meta, 7, null, "Un libro");
    premio.put("enjoyedOn", LUNES);
    assertThat(leer(premiar(ana, premio), "reward.enjoyedOn")).isEqualTo(LUNES);
    premio.put("removed", true);
    var quitado = premiar(ana, premio);
    assertThat(leer(quitado, "reward.removed")).isEqualTo(true);
    assertThat(leer(quitado, "reward.text")).isEqualTo("");
    assertThat(leer(quitado, "reward.enjoyedOn")).isNull();
    assertThat(leer(cambios(ana, 0, 200), "rewards[0].removed")).isEqualTo(true);
  }

  @Test
  void rf12_1_repetirUnPremioNoRepiteElCambio() throws Exception {
    var operacion = id();
    var premio = id();
    premiar(ana, operacion, premio(premio, meta, 7, null, "Un libro"));
    premiar(ana, premio(premio, meta, 7, null, "Un viaje"));
    var repetido = premiar(ana, operacion, premio(premio, meta, 7, null, "Un libro"));
    assertThat(leer(repetido, "reward.text")).isEqualTo("Un viaje");
    // La misma operación no sirve para otra cosa.
    assertThat(leer(empezar(ana, operacion, id(), meta, 21, LUNES), "errors[0].field"))
        .isEqualTo("operationId");
  }

  @Test
  void rf01_loAjenoRespondeIgualQueLoInexistente() throws Exception {
    var reto = id();
    var premio = id();
    empezar(ana, reto, meta, 21, LUNES);
    premiar(ana, premio(premio, meta, 7, null, "Un libro"));
    var luis = persona();
    var suya = id();
    crear(luis, suya);

    assertThat(leer(empezar(luis, id(), meta, 21, LUNES), "errors[0].code")).isEqualTo("NOT_FOUND");
    assertThat(empezar(luis, id(), meta, 21, LUNES))
        .isEqualTo(empezar(luis, id(), id(), 21, LUNES));
    assertThat(leer(terminar(luis, reto, "LEFT", LUNES), "errors[0].code")).isEqualTo("NOT_FOUND");
    assertThat(terminar(luis, reto, "LEFT", LUNES)).isEqualTo(terminar(luis, id(), "LEFT", LUNES));
    assertThat(premiar(luis, premio(id(), meta, 7, null, "x")))
        .isEqualTo(premiar(luis, premio(id(), id(), 7, null, "x")));
    assertThat(premiar(luis, premio(id(), suya, null, reto, "x")))
        .isEqualTo(premiar(luis, premio(id(), suya, null, id(), "x")));
    // Un id que ya usa otra persona no se puede tomar.
    assertThat(leer(empezar(luis, reto, suya, 21, LUNES), "errors[0].field")).isEqualTo("id");
    assertThat(leer(premiar(luis, premio(premio, suya, 7, null, "x")), "errors[0].field"))
        .isEqualTo("id");
    assertThat(leer(cambios(luis, 0, 200), "rewards.length()")).isEqualTo(0);
    assertThat(leer(cambios(luis, 0, 200), "challenges.length()")).isEqualTo(0);
  }

  @Test
  void rf12_2_premiosYRetosVanEnLasMismasPaginas() throws Exception {
    var reto = id();
    empezar(ana, reto, meta, 21, LUNES);
    premiar(ana, premio(id(), meta, 7, null, "a"));
    premiar(ana, premio(id(), meta, 30, null, "b"));
    premiar(ana, premio(id(), meta, null, reto, "c"));
    var vistas = new ArrayList<Integer>();
    int desde = 1;
    boolean hayMas = true;
    while (hayMas) {
      var pagina = cambios(ana, desde, 1);
      vistas.addAll(JsonPath.<List<Integer>>read(pagina, "$.data.r.challenges[*].revision"));
      vistas.addAll(JsonPath.<List<Integer>>read(pagina, "$.data.r.rewards[*].revision"));
      desde = (int) leer(pagina, "nextRevision");
      hayMas = (boolean) leer(pagina, "hasMore");
    }
    assertThat(vistas).containsExactly(2, 3, 4, 5);
    var alDia = cambios(ana, desde, 200);
    assertThat(leer(alDia, "nextRevision")).isEqualTo(5);
    assertThat(leer(alDia, "hasMore")).isEqualTo(false);
  }

  @Test
  void rnf12_losPremiosNoAparecenEnLosRegistros(CapturedOutput salida) throws Exception {
    premiar(ana, premio(id(), meta, 7, null, "premio secreto"));
    premiar(ana, premio(id(), meta, 8, null, "premio secreto"));
    cambios(ana, 0, 200);
    assertThat(salida.getAll()).doesNotContain("premio secreto");
  }

  @Test
  void rf01_6_borrarLaCuentaBorraSusPremiosYRetos() throws Exception {
    var reto = id();
    empezar(ana, reto, meta, 21, LUNES);
    premiar(ana, premio(id(), meta, null, reto, "c"));
    graphql(
        ana,
        "mutation($p: String!) { r: deleteAccount(password: $p) }",
        Map.of("p", "una clave larga"));
    assertThat(contar("challenges")).isZero();
    assertThat(contar("rewards")).isZero();
  }

  private int contar(String tabla) {
    return jdbc.sql("select count(*) from " + tabla + " where goal_id = ?")
        .param(UUID.fromString(meta))
        .query(Integer.class)
        .single();
  }

  private static String id() {
    return UUID.randomUUID().toString();
  }

  private void crear(String token, String id) throws Exception {
    mutacion(
        token,
        CREAR,
        id(),
        Map.of("id", id, "text", "Leer", "days", List.of("MON"), "effectiveFrom", LUNES));
  }

  private String empezar(String token, String reto, String idMeta, int dias, String desde)
      throws Exception {
    return empezar(token, id(), reto, idMeta, dias, desde);
  }

  private String empezar(
      String token, String operacion, String reto, String idMeta, int dias, String desde)
      throws Exception {
    return mutacion(
        token,
        EMPEZAR,
        operacion,
        Map.of("id", reto, "goalId", idMeta, "days", dias, "startedOn", desde));
  }

  private String terminar(String token, String reto, String fin, String fecha) throws Exception {
    return mutacion(token, TERMINAR, id(), Map.of("id", reto, "end", fin, "endedOn", fecha));
  }

  private static Map<String, Object> premio(
      String id, String idMeta, Integer logro, String reto, String texto) {
    var entrada = new HashMap<String, Object>(Map.of("id", id, "goalId", idMeta, "text", texto));
    entrada.put("milestone", logro);
    entrada.put("challengeId", reto);
    return entrada;
  }

  private String premiar(String token, Map<String, Object> entrada) throws Exception {
    return premiar(token, id(), entrada);
  }

  private String premiar(String token, String operacion, Map<String, Object> entrada)
      throws Exception {
    return mutacion(token, PREMIAR, operacion, entrada);
  }

  private String mutacion(
      String token, String consulta, String operacion, Map<String, Object> entrada)
      throws Exception {
    return graphql(token, consulta, Map.of("op", operacion, "input", entrada));
  }

  private String cambios(String token, int desde, int cuantos) throws Exception {
    return graphql(token, CAMBIOS, Map.of("desde", desde, "first", cuantos));
  }

  private String persona() throws Exception {
    var cuerpo =
        Map.of(
            "email", "r" + UUID.randomUUID() + "@ejemplo.com",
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
              solicitud.setRemoteAddr("10.9.0.2");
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

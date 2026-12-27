package com.mismetas.goal.adapter.in.graphql;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;

import com.jayway.jsonpath.JsonPath;
import com.mismetas.IntegrationTest;
import java.nio.charset.StandardCharsets;
import java.time.LocalDate;
import java.time.ZoneOffset;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.Callable;
import java.util.concurrent.Executors;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import tools.jackson.databind.json.JsonMapper;

/** RF-20 a RF-22 en la API: cantidad, duración e importante. */
@IntegrationTest
class AmountApiTest {

  private static final String META = "goal { id target unit durationMinutes important revision }";
  private static final String REGISTRO = "checkIn { id status skipped amount target revision }";
  private static final String LUNES = "2026-01-05";
  private static final String HOY = LocalDate.now(ZoneOffset.UTC).toString();

  @Autowired MockMvc mvc;
  @Autowired JsonMapper json;

  private String ana;
  private final String meta = UUID.randomUUID().toString();

  @BeforeEach
  void preparar() throws Exception {
    ana = persona();
    crear(ana, meta, Map.of("target", 8, "unit", "vasos"));
  }

  @Test
  void rf20_1_laMetaGuardaSuCantidadYSeCambiaPorDuracion() throws Exception {
    assertThat(leer(cambios(ana), "goals[0].target")).isEqualTo(8);
    assertThat(leer(cambios(ana), "goals[0].unit")).isEqualTo("vasos");
    assertThat(leer(cambios(ana), "goals[0].important")).isEqualTo(false);

    var entrada = new HashMap<String, Object>(Map.of("id", meta, "baseRevision", 1));
    entrada.put("target", null);
    entrada.put("unit", null);
    entrada.put("durationMinutes", 20);
    entrada.put("important", true);
    var editada = editar(entrada);
    assertThat(leer(editada, "goal.target")).isNull();
    assertThat(leer(editada, "goal.unit")).isNull();
    assertThat(leer(editada, "goal.durationMinutes")).isEqualTo(20);
    assertThat(leer(editada, "goal.important")).isEqualTo(true);
  }

  @Test
  void s67_cantidadYDuracionJuntasNoSeAceptan() throws Exception {
    esInvalido(
        editar(Map.of("id", meta, "baseRevision", 1, "durationMinutes", 20)), "durationMinutes");
    esInvalido(editar(Map.of("id", meta, "baseRevision", 1, "target", 1000)), "target");
    var nulo = new HashMap<String, Object>(Map.of("id", meta, "baseRevision", 1));
    nulo.put("important", null);
    esInvalido(editar(nulo), "important");
  }

  @Test
  void rf20_2_sumarHastaLlegarLaCumple() throws Exception {
    var cinco = sumar(ana, LUNES, 5);
    assertThat(leer(cinco, "checkIn.amount")).isEqualTo(5);
    assertThat(leer(cinco, "checkIn.target")).isEqualTo(8);
    assertThat(leer(cinco, "checkIn.status")).isEqualTo("NONE");
    assertThat(leer(sumar(ana, LUNES, 3), "checkIn.status")).isEqualTo("DONE");
    assertThat(leer(sumar(ana, LUNES, -1), "checkIn.status")).isEqualTo("NONE");
    assertThat(leer(cambios(ana), "checkIns[0].amount")).isEqualTo(7);
  }

  @Test
  void rf12_1_repetirUnaSumaNoSumaDosVeces() throws Exception {
    var operacion = UUID.randomUUID().toString();
    sumar(ana, operacion, LUNES, 2);
    assertThat(leer(sumar(ana, operacion, LUNES, 2), "checkIn.amount")).isEqualTo(2);
    esInvalido(sumar(ana, operacion, "2026-01-06", 2), "operationId");
  }

  @Test
  void rf20_5_lasSumasSimultaneasSeJuntan() throws Exception {
    try (var telefonos = Executors.newFixedThreadPool(5)) {
      Callable<String> suma = () -> sumar(ana, LUNES, 1);
      var envios = telefonos.invokeAll(Collections.nCopies(10, suma));
      for (var envio : envios) {
        assertThat(leer(envio.get(), "errors.length()")).isEqualTo(0);
      }
    }
    assertThat(leer(cambios(ana), "checkIns.length()")).isEqualTo(1);
    assertThat(leer(cambios(ana), "checkIns[0].amount")).isEqualTo(10);
    assertThat(leer(cambios(ana), "checkIns[0].status")).isEqualTo("DONE");
  }

  @Test
  void rf20_6_cambiarLaCantidadNoTocaLosDiasAnterioresPeroSiHoy() throws Exception {
    sumar(ana, LUNES, 5);
    sumar(ana, HOY, 5);
    editar(Map.of("id", meta, "baseRevision", 1, "target", 6));
    assertThat(leer(sumar(ana, LUNES, 1), "checkIn.target")).isEqualTo(8);
    var hoy = sumar(ana, HOY, 1);
    assertThat(leer(hoy, "checkIn.target")).isEqualTo(6);
    assertThat(leer(hoy, "checkIn.status")).isEqualTo("DONE");
  }

  @Test
  void rnf10_laApp8CompletaYDesmarcaSinSaberDeLaCantidad() throws Exception {
    sumar(ana, LUNES, 3);
    assertThat(leer(marcar("DONE"), "checkIn.amount")).isEqualTo(8);
    assertThat(leer(marcar("NONE"), "checkIn.amount")).isEqualTo(0);
  }

  @Test
  void rf20_loQueNoSePuedeSumar() throws Exception {
    esInvalido(sumar(ana, LUNES, 0), "delta");
    esInvalido(sumar(ana, LUNES, 1000), "delta");
    esInvalido(sumar(ana, "2026-01-04", 1), "localDate");
    var simple = UUID.randomUUID().toString();
    crear(ana, simple, Map.of());
    esInvalido(sumar(ana, UUID.randomUUID().toString(), simple, LUNES, 1), "goalId");
  }

  @Test
  void rf01_sumarEnUnaMetaAjenaRespondeIgualQueEnUnaInexistente() throws Exception {
    var luis = persona();
    var ajena = sumar(luis, LUNES, 1);
    assertThat(leer(ajena, "errors[0].code")).isEqualTo("NOT_FOUND");
    var inexistente =
        sumar(luis, UUID.randomUUID().toString(), UUID.randomUUID().toString(), LUNES, 1);
    assertThat(ajena).isEqualTo(inexistente);
    assertThat(leer(cambios(ana), "checkIns.length()")).isEqualTo(0);
  }

  private static void esInvalido(String respuesta, String campo) {
    assertThat(leer(respuesta, "errors[0].code")).isEqualTo("VALIDATION");
    assertThat(leer(respuesta, "errors[0].field")).isEqualTo(campo);
  }

  private void crear(String token, String id, Map<String, Object> medida) throws Exception {
    var entrada = new HashMap<String, Object>(medida);
    entrada.putAll(
        Map.of("id", id, "text", "Agua", "days", List.of("MON"), "effectiveFrom", LUNES));
    operar(token, "createGoal", "CreateGoalInput", META, UUID.randomUUID().toString(), entrada);
  }

  private String editar(Map<String, Object> entrada) throws Exception {
    return operar(
        ana, "updateGoal", "UpdateGoalInput", META, UUID.randomUUID().toString(), entrada);
  }

  /** Sin {@code skipped}, como la app 8. */
  private String marcar(String estado) throws Exception {
    var entrada =
        Map.<String, Object>of(
            "id",
            UUID.randomUUID().toString(),
            "goalId",
            meta,
            "localDate",
            LUNES,
            "status",
            estado);
    return operar(
        ana, "recordCheckIn", "CheckInInput", REGISTRO, UUID.randomUUID().toString(), entrada);
  }

  private String sumar(String token, String fecha, int cuanto) throws Exception {
    return sumar(token, UUID.randomUUID().toString(), fecha, cuanto);
  }

  private String sumar(String token, String operacion, String fecha, int cuanto) throws Exception {
    return sumar(token, operacion, meta, fecha, cuanto);
  }

  private String sumar(String token, String operacion, String id, String fecha, int cuanto)
      throws Exception {
    var entrada =
        Map.<String, Object>of(
            "id", UUID.randomUUID().toString(), "goalId", id, "localDate", fecha, "delta", cuanto);
    return operar(token, "addAmount", "AmountInput", REGISTRO, operacion, entrada);
  }

  private String operar(
      String token,
      String nombre,
      String tipo,
      String campos,
      String operacion,
      Map<String, Object> entrada)
      throws Exception {
    var consulta =
        "mutation($op: ID!, $input: %s!) { r: %s(operationId: $op, input: $input) { %s errors { code field } } }"
            .formatted(tipo, nombre, campos);
    return graphql(token, consulta, Map.of("op", operacion, "input", entrada));
  }

  private String cambios(String token) throws Exception {
    var consulta =
        """
        { r: changes(sinceRevision: 0) { goals { id target unit durationMinutes important }
          checkIns { status amount target } } }
        """;
    return graphql(token, consulta, Map.of());
  }

  private String persona() throws Exception {
    var cuerpo =
        Map.of(
            "email", "c" + UUID.randomUUID() + "@ejemplo.com",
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
              solicitud.setRemoteAddr("10.12.0.1");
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

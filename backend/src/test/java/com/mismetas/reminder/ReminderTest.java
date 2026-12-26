package com.mismetas.reminder;

import static org.assertj.core.api.Assertions.assertThat;

import com.jayway.jsonpath.JsonPath;
import com.mismetas.IntegrationTest;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;
import org.springframework.test.web.servlet.request.MockMvcRequestBuilders;
import tools.jackson.databind.json.JsonMapper;

@IntegrationTest
class ReminderTest {

  private static final String CAMPOS =
      "{ morningTime morningEnabled eveningTime eveningEnabled revision }";
  private static final String GUARDAR =
      "mutation($op: ID!, $input: ReminderInput!) {"
          + " r: updateReminders(operationId: $op, input: $input) { reminders "
          + CAMPOS
          + " errors { code } } }";
  private static final String CAMBIOS =
      "query($desde: Int!, $n: Int!) { r: changes(sinceRevision: $desde, first: $n) {"
          + " goals { id } reminders "
          + CAMPOS
          + " nextRevision hasMore } }";
  private static final String CREAR =
      "mutation($op: ID!, $input: CreateGoalInput!) {"
          + " r: createGoal(operationId: $op, input: $input) { goal { id } errors { code } } }";

  @Autowired MockMvc mvc;
  @Autowired JsonMapper json;

  private String ana;

  @BeforeEach
  void registrar() throws Exception {
    ana = persona();
  }

  @Test
  void rf06_1_sinCambiosNoSeEnvian() throws Exception {
    assertThat(leer(cambios(ana, 0, 200), "reminders")).isNull();
  }

  @Test
  void rf06_1_unHorarioCambiadoLlegaAlOtroTelefono() throws Exception {
    var guardado = guardar(ana, UUID.randomUUID(), "06:15", false);
    assertThat(leer(guardado, "errors.length()")).isEqualTo(0);
    assertThat(leer(guardado, "reminders.revision")).isEqualTo(1);

    var recibido = cambios(ana, 0, 200);
    assertThat(leer(recibido, "reminders.morningTime").toString()).startsWith("06:15");
    assertThat(leer(recibido, "reminders.eveningEnabled")).isEqualTo(false);
    assertThat(leer(recibido, "nextRevision")).isEqualTo(1);
    assertThat(leer(cambios(ana, 1, 200), "reminders")).isNull();
  }

  @Test
  void rf12_ganaLaUltimaOperacionRecibida() throws Exception {
    guardar(ana, UUID.randomUUID(), "06:15", true);
    guardar(ana, UUID.randomUUID(), "09:30", true);
    assertThat(leer(cambios(ana, 0, 200), "reminders.morningTime").toString()).startsWith("09:30");
  }

  @Test
  void p07_repetirDevuelveElEstadoActualSinCambiarlo() throws Exception {
    var operacion = UUID.randomUUID();
    guardar(ana, operacion, "06:15", true);
    guardar(ana, UUID.randomUUID(), "09:30", true);
    var repetida = guardar(ana, operacion, "06:15", true);
    assertThat(leer(repetida, "reminders.morningTime").toString()).startsWith("09:30");
    assertThat(leer(repetida, "reminders.revision")).isEqualTo(2);
  }

  @Test
  void rf12_unaOperacionDeOtroCambioSeRechaza() throws Exception {
    var operacion = UUID.randomUUID();
    crearMeta(operacion);
    var respuesta = guardar(ana, operacion, "06:15", true);
    assertThat(leer(respuesta, "reminders")).isNull();
    assertThat(leer(respuesta, "errors[0].code")).isEqualTo("VALIDATION");
  }

  @Test
  void rf12_2_losHorariosRespetanLasPaginas() throws Exception {
    crearMeta(UUID.randomUUID());
    guardar(ana, UUID.randomUUID(), "06:15", true);
    var primera = cambios(ana, 0, 1);
    assertThat(leer(primera, "reminders")).isNull();
    assertThat(leer(primera, "hasMore")).isEqualTo(true);
    var segunda = cambios(ana, 1, 1);
    assertThat(leer(segunda, "reminders")).isNotNull();
    assertThat(leer(segunda, "hasMore")).isEqualTo(false);
  }

  @Test
  void rf01_cadaPersonaVeSoloSusHorarios() throws Exception {
    guardar(ana, UUID.randomUUID(), "06:15", true);
    assertThat(leer(cambios(persona(), 0, 200), "reminders")).isNull();
  }

  private void crearMeta(UUID operacion) throws Exception {
    pedir(
        ana,
        CREAR,
        Map.of(
            "op",
            operacion,
            "input",
            Map.of(
                "id",
                UUID.randomUUID(),
                "text",
                "Leer",
                "days",
                List.of("MON"),
                "effectiveFrom",
                "2026-01-05")));
  }

  private String guardar(String token, UUID operacion, String manana, boolean noche)
      throws Exception {
    return pedir(
        token,
        GUARDAR,
        Map.of(
            "op",
            operacion,
            "input",
            Map.of(
                "morningTime",
                manana,
                "morningEnabled",
                true,
                "eveningTime",
                "20:40",
                "eveningEnabled",
                noche)));
  }

  private String cambios(String token, int desde, int cantidad) throws Exception {
    return pedir(token, CAMBIOS, Map.of("desde", desde, "n", cantidad));
  }

  private String pedir(String token, String consulta, Map<String, ?> variables) throws Exception {
    return enviar(
        MockMvcRequestBuilders.post("/graphql").header("Authorization", "Bearer " + token),
        Map.of("query", consulta, "variables", variables));
  }

  private String persona() throws Exception {
    var datos =
        Map.of(
            "email", "r" + UUID.randomUUID() + "@ejemplo.com",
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
    return fin.getResponse().getContentAsString();
  }

  private static Object leer(String respuesta, String campo) {
    return JsonPath.read(respuesta, "$.data.r." + campo);
  }
}

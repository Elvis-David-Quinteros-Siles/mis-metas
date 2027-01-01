package com.mismetas.goal.adapter.in.graphql;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;

import com.jayway.jsonpath.JsonPath;
import com.mismetas.IntegrationTest;
import java.nio.charset.StandardCharsets;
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

/** RF-25 en la API: las áreas y las metas que las usan. */
@IntegrationTest
@ExtendWith(OutputCaptureExtension.class)
class AreaApiTest {

  private static final String DE_LA_APP = "00000000-0000-7000-8000-000000000001";
  private static final String GUARDAR =
      """
      mutation($op: ID!, $input: AreaInput!) { r: saveArea(operationId: $op, input: $input) {
        area { id name style removed revision } errors { code field } } }
      """;
  private static final String CREAR =
      """
      mutation($op: ID!, $input: CreateGoalInput!) { r: createGoal(operationId: $op, input: $input) {
        goal { id areaId } errors { code field } } }
      """;
  private static final String EDITAR =
      """
      mutation($op: ID!, $input: UpdateGoalInput!) { r: updateGoal(operationId: $op, input: $input) {
        goal { id areaId } errors { code field } } }
      """;
  private static final String CAMBIOS =
      """
      { r: changes(sinceRevision: 0) {
        goals { areaId } areas { id name style removed } } }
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
  void rf25_2_unAreaSeCreaSeCambiaYSeQuita() throws Exception {
    var area = nuevoId();
    assertThat(leer(guardar(ana, area, " Música ", 7, false), "area.name")).isEqualTo("Música");
    guardar(ana, area, "Guitarra", 8, false);
    assertThat(leer(cambios(ana), "areas.length()")).isEqualTo(1);
    assertThat(leer(cambios(ana), "areas[0].name")).isEqualTo("Guitarra");
    assertThat(leer(cambios(ana), "areas[0].style")).isEqualTo(8);
    guardar(ana, area, "Guitarra", 8, true);
    assertThat(leer(cambios(ana), "areas[0].removed")).isEqualTo(true);
    assertThat(leer(cambios(ana), "areas[0].name")).isEqualTo("");
  }

  @Test
  void rf25_2_quitarUnAreaNoCambiaSusMetas() throws Exception {
    var area = nuevoId();
    guardar(ana, area, "Música", 7, false);
    crear(ana, nuevoId(), area);
    guardar(ana, area, "", 7, true);
    assertThat(leer(cambios(ana), "goals[0].areaId")).isEqualTo(area);
  }

  @Test
  void rf25_1_lasAreasDeLaAppNoNecesitanCrearse() throws Exception {
    var meta = nuevoId();
    assertThat(leer(crear(ana, meta, DE_LA_APP), "goal.areaId")).isEqualTo(DE_LA_APP);
    assertThat(leer(cambios(ana), "areas.length()")).isEqualTo(0);
    // Dos teléfonos la cambian: vale el último y hay una sola.
    guardar(ana, DE_LA_APP, "Cuerpo", 0, false);
    guardar(ana, DE_LA_APP, "Mi salud", 1, false);
    assertThat(leer(cambios(ana), "areas.length()")).isEqualTo(1);
    assertThat(leer(cambios(ana), "areas[0].name")).isEqualTo("Mi salud");

    var sinArea = new HashMap<String, Object>(Map.of("id", meta, "baseRevision", 1));
    sinArea.put("areaId", null);
    assertThat(leer(operar(ana, EDITAR, nuevoId(), sinArea), "goal.areaId")).isNull();
  }

  @Test
  void rf25_2_losDatosTienenLimites() throws Exception {
    assertThat(leer(guardar(ana, nuevoId(), " ", 0, false), "errors[0].field")).isEqualTo("name");
    assertThat(leer(guardar(ana, nuevoId(), "a".repeat(31), 0, false), "errors[0].field"))
        .isEqualTo("name");
    for (var estilo : List.of(-1, 12)) {
      assertThat(leer(guardar(ana, nuevoId(), "Música", estilo, false), "errors[0].field"))
          .isEqualTo("style");
    }
  }

  @Test
  void rf01_unAreaAjenaRespondeComoUnaInexistente() throws Exception {
    var area = nuevoId();
    guardar(ana, area, "Música", 7, false);
    var luis = persona();
    var ajena = crear(luis, nuevoId(), area);
    assertThat(leer(ajena, "errors[0].field")).isEqualTo("areaId");
    assertThat(ajena).isEqualTo(crear(luis, nuevoId(), nuevoId()));
    assertThat(leer(cambios(luis), "areas.length()")).isEqualTo(0);
    // Con el mismo id, cada persona tiene la suya.
    guardar(luis, area, "Cocina", 2, false);
    assertThat(leer(cambios(ana), "areas[0].name")).isEqualTo("Música");
  }

  @Test
  void rf12_1_repetirLaOperacionNoRepiteElCambio() throws Exception {
    var area = nuevoId();
    var operacion = nuevoId();
    var entrada = Map.<String, Object>of("id", area, "name", "Música", "style", 7);
    operar(ana, GUARDAR, operacion, entrada);
    guardar(ana, area, "Guitarra", 7, false);
    assertThat(leer(operar(ana, GUARDAR, operacion, entrada), "area.name")).isEqualTo("Guitarra");
    var otra = Map.<String, Object>of("id", nuevoId(), "name", "Música", "style", 7);
    assertThat(leer(operar(ana, GUARDAR, operacion, otra), "errors[0].field"))
        .isEqualTo("operationId");
  }

  @Test
  void rnf15_elNombreNoApareceEnLosRegistros(CapturedOutput salida) throws Exception {
    guardar(ana, nuevoId(), "Zanahoria", 1, false);
    guardar(ana, nuevoId(), "Zanahoria".repeat(5), 1, false);
    assertThat(salida.getAll()).doesNotContain("Zanahoria");
  }

  @Test
  void rf01_6_borrarLaCuentaBorraSusAreas() throws Exception {
    var area = nuevoId();
    guardar(ana, area, "Música", 7, false);
    var borrar = "mutation($p: String!) { r: deleteAccount(password: $p) }";
    graphql(ana, borrar, Map.of("p", "una clave larga"));
    var quedan = jdbc.sql("select count(*) from areas where id = ?::uuid").param(area);
    assertThat(quedan.query(Integer.class).single()).isZero();
  }

  private static String nuevoId() {
    return UUID.randomUUID().toString();
  }

  private String guardar(String token, String id, String nombre, int estilo, boolean quitada)
      throws Exception {
    return operar(
        token,
        GUARDAR,
        nuevoId(),
        Map.of("id", id, "name", nombre, "style", estilo, "removed", quitada));
  }

  private String crear(String token, String id, String area) throws Exception {
    return operar(
        token,
        CREAR,
        nuevoId(),
        Map.of(
            "id",
            id,
            "text",
            "Leer",
            "days",
            List.of("MON"),
            "effectiveFrom",
            "2026-01-05",
            "areaId",
            area));
  }

  private String operar(
      String token, String consulta, String operacion, Map<String, Object> entrada)
      throws Exception {
    return graphql(token, consulta, Map.of("op", operacion, "input", entrada));
  }

  private String cambios(String token) throws Exception {
    return graphql(token, CAMBIOS, Map.of());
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
              solicitud.setRemoteAddr("10.9.0.3");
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

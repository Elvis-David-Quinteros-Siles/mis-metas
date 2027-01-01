package com.mismetas;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;

import com.jayway.jsonpath.JsonPath;
import graphql.language.EnumTypeDefinition;
import graphql.language.EnumValueDefinition;
import graphql.schema.idl.SchemaParser;
import java.nio.charset.StandardCharsets;
import java.util.Arrays;
import java.util.Map;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.core.io.ClassPathResource;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import tools.jackson.databind.json.JsonMapper;

/** Una app ya publicada, con sus operaciones exactas en un archivo que no se edita. */
@IntegrationTest
abstract class AppPublicada {

  @Autowired MockMvc mvc;
  @Autowired JsonMapper json;

  private final String archivo;
  private Map<String, String> operaciones;
  private String token;
  final String meta = UUID.randomUUID().toString();

  AppPublicada(String archivo) {
    this.archivo = archivo;
  }

  @BeforeEach
  void preparar() throws Exception {
    operaciones =
        JsonPath.read(
            new ClassPathResource(archivo).getContentAsString(StandardCharsets.UTF_8), "$");
    var cuerpo =
        Map.of(
            "email",
            "app" + UUID.randomUUID() + "@ejemplo.com",
            "password",
            "una clave larga",
            "timeZone",
            "America/La_Paz");
    token = JsonPath.read(peticion("/auth/register", cuerpo), "$.accessToken");
  }

  static void comprobarQueNoCrecen(Map<String, String> conocidos) throws Exception {
    var esquema =
        new SchemaParser()
            .parse(
                new ClassPathResource("graphql/schema.graphqls")
                    .getContentAsString(StandardCharsets.UTF_8));
    conocidos.forEach((tipo, valores) ->
        assertThat(esquema.getTypeOrNull(tipo, EnumTypeDefinition.class).getEnumValueDefinitions())
            .as(tipo)
            .extracting(EnumValueDefinition::getName)
            .containsExactlyInAnyOrderElementsOf(Arrays.asList(valores.split(" "))));
  }

  static Map<String, Object> mutacion(String nombre, String tipo, Map<String, ?> entrada) {
    var consulta =
        "mutation($op: ID!, $input: %s!) { %s(operationId: $op, input: $input) { errors { code } } }"
            .formatted(tipo, nombre);
    return Map.of(
        "query",
        consulta,
        "variables",
        Map.of("op", UUID.randomUUID().toString(), "input", entrada));
  }

  String cambios() throws Exception {
    return enviar("changes", Map.of("since", 0));
  }

  String porId(String operacion) throws Exception {
    return enviar(operacion, Map.of("operationId", UUID.randomUUID().toString(), "id", meta));
  }

  String operar(String operacion, Map<String, Object> entrada) throws Exception {
    var respuesta =
        enviar(operacion, Map.of("operationId", UUID.randomUUID().toString(), "input", entrada));
    assertThat(leer(respuesta, operacion + ".errors.length()")).isEqualTo(0);
    return respuesta;
  }

  /** La app se detiene si la respuesta trae {@code errors}. */
  String enviar(String operacion, Map<String, Object> variables) throws Exception {
    var cuerpo = Map.of("query", operaciones.get(operacion), "variables", variables);
    var respuesta = peticion("/graphql", cuerpo);
    assertThat(JsonPath.<Map<String, Object>>read(respuesta, "$"))
        .as(operacion + ": " + respuesta)
        .doesNotContainKey("errors");
    return respuesta;
  }

  String peticion(String ruta, Map<String, ?> cuerpo) throws Exception {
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

  static Object leer(String respuesta, String ruta) {
    return JsonPath.read(respuesta, "$.data." + ruta);
  }
}

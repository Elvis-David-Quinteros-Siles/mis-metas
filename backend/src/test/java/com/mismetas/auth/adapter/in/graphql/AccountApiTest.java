package com.mismetas.auth.adapter.in.graphql;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;

import com.jayway.jsonpath.JsonPath;
import com.mismetas.IntegrationTest;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.mock.web.MockHttpServletResponse;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

@IntegrationTest
class AccountApiTest {

  private static final String CLAVE = "una clave larga";

  @Autowired MockMvc mvc;
  @Autowired JdbcClient jdbc;

  private final String correo = "c" + UUID.randomUUID() + "@ejemplo.com";
  private String acceso;
  private String renovacion;

  @BeforeEach
  void registrar() throws Exception {
    var cuerpo =
        "{\"email\":\"%s\",\"password\":\"%s\",\"timeZone\":\"America/La_Paz\"}"
            .formatted(correo, CLAVE);
    var respuesta = enviar(post("/auth/register"), cuerpo).getContentAsString();
    acceso = JsonPath.read(respuesta, "$.accessToken");
    renovacion = JsonPath.read(respuesta, "$.refreshToken");
  }

  @Test
  void rf01_meDevuelveSoloLaCuentaDelToken() throws Exception {
    var respuesta = graphql("{ me { id email timeZone } }").getContentAsString();
    assertThat(JsonPath.<String>read(respuesta, "$.data.me.email")).isEqualTo(correo);
    assertThat(JsonPath.<String>read(respuesta, "$.data.me.timeZone")).isEqualTo("America/La_Paz");
  }

  @Test
  void rf01_seCambiaLaZonaHoraria() throws Exception {
    var respuesta =
        graphql("mutation { updateTimeZone(timeZone: \\\"Europe/Madrid\\\") { timeZone } }")
            .getContentAsString();
    assertThat(JsonPath.<String>read(respuesta, "$.data.updateTimeZone.timeZone"))
        .isEqualTo("Europe/Madrid");

    var error =
        graphql("mutation { updateTimeZone(timeZone: \\\"Marte\\\") { timeZone } }")
            .getContentAsString();
    assertThat(JsonPath.<String>read(error, "$.errors[0].extensions.classification"))
        .isEqualTo("BAD_REQUEST");
  }

  @Test
  void rf01_6_conContrasenaIncorrectaNoSeBorraNada() throws Exception {
    assertThat(borrar("otra clave larga")).isFalse();
    assertThat(borrar("corta")).isFalse();
    assertThat(cuentas()).isEqualTo(1);
  }

  @Test
  void rf01_6_borrarLaCuentaInvalidaTodosLosTokens() throws Exception {
    assertThat(borrar(CLAVE)).isTrue();
    assertThat(cuentas()).isZero();
    assertThat(graphql("{ me { id } }").getStatus()).isEqualTo(401);
    var renovar = enviar(post("/auth/refresh"), "{\"refreshToken\":\"%s\"}".formatted(renovacion));
    assertThat(renovar.getStatus()).isEqualTo(401);
  }

  @Test
  void rf01_laIntrospeccionEstaApagada() throws Exception {
    var respuesta = graphql("{ __schema { types { name } } }").getContentAsString();
    assertThat(JsonPath.<Integer>read(respuesta, "$.errors.length()")).isPositive();
  }

  private boolean borrar(String clave) throws Exception {
    var respuesta =
        graphql("mutation { deleteAccount(password: \\\"" + clave + "\\\") }").getContentAsString();
    return JsonPath.read(respuesta, "$.data.deleteAccount");
  }

  private int cuentas() {
    return jdbc.sql("select count(*) from users where email = ?")
        .param(correo)
        .query(Integer.class)
        .single();
  }

  private MockHttpServletResponse graphql(String consulta) throws Exception {
    return enviar(
        post("/graphql").header("Authorization", "Bearer " + acceso),
        "{\"query\":\"" + consulta + "\"}");
  }

  private MockHttpServletResponse enviar(MockHttpServletRequestBuilder ruta, String cuerpo)
      throws Exception {
    return mvc.perform(
            ruta.contentType(MediaType.APPLICATION_JSON)
                .content(cuerpo)
                .with(solicitud -> {
                  solicitud.setRemoteAddr("10.2.0.1");
                  return solicitud;
                }))
        .andReturn()
        .getResponse();
  }
}

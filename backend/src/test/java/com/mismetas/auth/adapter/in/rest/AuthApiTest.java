package com.mismetas.auth.adapter.in.rest;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;

import com.jayway.jsonpath.JsonPath;
import com.mismetas.IntegrationTest;
import java.time.Instant;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.system.CapturedOutput;
import org.springframework.boot.test.system.OutputCaptureExtension;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.mock.web.MockHttpServletResponse;
import org.springframework.test.web.servlet.MockMvc;

@IntegrationTest
@ExtendWith(OutputCaptureExtension.class)
class AuthApiTest {

  private static final String CLAVE = "una clave larga";

  @Autowired MockMvc mvc;
  @Autowired JdbcClient jdbc;

  private final String correo = "p" + UUID.randomUUID() + "@ejemplo.com";
  private final String ip =
      "10.1." + (int) (Math.random() * 250) + "." + (int) (Math.random() * 250);

  @Test
  void rf01_1_registroCreaLaCuentaYEntregaTokens() throws Exception {
    var respuesta = registrar(correo, CLAVE);
    assertThat(respuesta.getStatus()).isEqualTo(201);
    assertThat(leer(respuesta, "$.accessToken")).isNotBlank();
    assertThat(leer(respuesta, "$.refreshToken")).isNotBlank();
    assertThat(Instant.parse(leer(respuesta, "$.accessExpiresAt"))).isAfter(Instant.now());

    var hash =
        jdbc.sql("select password_hash from users where email = ?")
            .param(correo)
            .query(String.class)
            .single();
    assertThat(hash).startsWith("$argon2id$");
  }

  @Test
  void rf01_1_erroresDeRegistroTienenCodigoEstable() throws Exception {
    registrar(correo, CLAVE);
    comprobarError(registrar(correo.toUpperCase(), CLAVE), 409, "EMAIL_TAKEN");
    comprobarError(registrar("no-es-correo", CLAVE), 400, "INVALID_EMAIL");
    comprobarError(registrar("otra" + correo, "corta"), 400, "INVALID_PASSWORD");
    comprobarError(
        enviar(
            "/auth/register",
            "{\"email\":\"x%s\",\"password\":\"%s\",\"timeZone\":\"Marte\"}"
                .formatted(correo, CLAVE)),
        400,
        "INVALID_TIME_ZONE");
    comprobarError(enviar("/auth/register", "{esto no es json"), 400, "INVALID_REQUEST");
  }

  @Test
  void rf01_2_mismaRespuestaParaCorreoOContrasenaIncorrectos() throws Exception {
    registrar(correo, CLAVE);
    var claveMala = entrar(correo, "otra clave larga");
    var correoMalo = entrar("nadie" + correo, CLAVE);
    comprobarError(claveMala, 401, "INVALID_CREDENTIALS");
    assertThat(correoMalo.getStatus()).isEqualTo(claveMala.getStatus());
    assertThat(correoMalo.getContentAsString()).isEqualTo(claveMala.getContentAsString());
    assertThat(entrar(correo, CLAVE).getStatus()).isEqualTo(200);
  }

  @Test
  void rf01_7_renovarToleraUnaRespuestaPerdidaYRevocaLaReutilizacion() throws Exception {
    var primero = leer(registrar(correo, CLAVE), "$.refreshToken");
    var perdido = leer(renovar(primero), "$.refreshToken");
    var recibido = leer(renovar(primero), "$.refreshToken");
    assertThat(recibido).isNotEqualTo(perdido);

    var vigente = renovar(recibido);
    assertThat(vigente.getStatus()).isEqualTo(200);

    comprobarError(renovar(primero), 401, "SESSION_REJECTED");
    comprobarError(renovar(leer(vigente, "$.refreshToken")), 401, "SESSION_REJECTED");
  }

  @Test
  void rf01_5_cerrarSesionRevocaElTokenYSePuedeRepetir() throws Exception {
    var token = leer(registrar(correo, CLAVE), "$.refreshToken");
    assertThat(cerrar(token).getStatus()).isEqualTo(204);
    assertThat(cerrar(token).getStatus()).isEqualTo(204);
    comprobarError(renovar(token), 401, "SESSION_REJECTED");
  }

  @Test
  void rf01_1_demasiadosIntentosPorCuentaSeDetienen() throws Exception {
    registrar(correo, CLAVE);
    for (int i = 0; i < 10; i++) {
      assertThat(entrar(correo, "otra clave larga").getStatus()).isEqualTo(401);
    }
    comprobarError(entrar(correo, CLAVE), 429, "RATE_LIMITED");
    assertThat(entrar("otra" + correo, CLAVE).getStatus()).isEqualTo(401);
  }

  @Test
  void rf01_1_demasiadosIntentosPorDireccionSeDetienen() throws Exception {
    for (int i = 0; i < 100; i++) {
      assertThat(renovar("inventado").getStatus()).isEqualTo(401);
    }
    comprobarError(renovar("inventado"), 429, "RATE_LIMITED");
  }

  @Test
  void rnf05_losRegistrosDelSistemaNoContienenDatosPrivados(CapturedOutput salida)
      throws Exception {
    var token = leer(registrar(correo, CLAVE), "$.refreshToken");
    registrar(correo, CLAVE);
    entrar(correo, "otra clave larga");
    renovar(token);
    enviar("/auth/login", "{\"email\":\"" + correo + "\",\"password\":\"" + CLAVE + "\"");
    assertThat(salida.getAll()).doesNotContain(correo, CLAVE, "otra clave larga", token);
  }

  private MockHttpServletResponse registrar(String email, String password) throws Exception {
    return enviar(
        "/auth/register",
        "{\"email\":\"%s\",\"password\":\"%s\",\"timeZone\":\"America/La_Paz\"}"
            .formatted(email, password));
  }

  private MockHttpServletResponse entrar(String email, String password) throws Exception {
    return enviar(
        "/auth/login", "{\"email\":\"%s\",\"password\":\"%s\"}".formatted(email, password));
  }

  private MockHttpServletResponse renovar(String token) throws Exception {
    return enviar("/auth/refresh", "{\"refreshToken\":\"%s\"}".formatted(token));
  }

  private MockHttpServletResponse cerrar(String token) throws Exception {
    return enviar("/auth/logout", "{\"refreshToken\":\"%s\"}".formatted(token));
  }

  private MockHttpServletResponse enviar(String ruta, String cuerpo) throws Exception {
    return mvc.perform(
            post(ruta)
                .contentType(MediaType.APPLICATION_JSON)
                .content(cuerpo)
                .with(solicitud -> {
                  solicitud.setRemoteAddr(ip);
                  return solicitud;
                }))
        .andReturn()
        .getResponse();
  }

  private static void comprobarError(MockHttpServletResponse respuesta, int estado, String codigo)
      throws Exception {
    assertThat(respuesta.getStatus()).isEqualTo(estado);
    assertThat(respuesta.getContentType()).startsWith("application/problem+json");
    assertThat(leer(respuesta, "$.code")).isEqualTo(codigo);
  }

  private static String leer(MockHttpServletResponse respuesta, String ruta) throws Exception {
    return JsonPath.read(respuesta.getContentAsString(), ruta);
  }
}

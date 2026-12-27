package com.mismetas.auth.adapter.in.rest;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;

import com.jayway.jsonpath.JsonPath;
import com.mismetas.BuzonDePrueba.Buzon;
import com.mismetas.BuzonDePrueba.Carta;
import com.mismetas.GoogleDePrueba;
import com.mismetas.IntegrationTest;
import java.time.Duration;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;
import java.util.concurrent.Callable;
import java.util.concurrent.Executors;
import org.junit.jupiter.api.AfterEach;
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
class RecoveryApiTest {

  private static final String CLAVE = "una clave larga";
  private static final String NUEVA = "otra clave larga";

  @Autowired MockMvc mvc;
  @Autowired JdbcClient jdbc;
  @Autowired Buzon buzon;
  @Autowired GoogleDePrueba google;

  private final String correo = "p" + UUID.randomUUID() + "@ejemplo.com";
  private final String ip =
      "10.2." + (int) (Math.random() * 250) + "." + (int) (Math.random() * 250);

  @AfterEach
  void arreglarBuzon() {
    buzon.disponible = true;
    buzon.falla = false;
  }

  @Test
  void rf24_3_elCodigoCambiaLaContrasenaEntraYCierraLasDemasSesiones() throws Exception {
    var antes = leer(registrar(), "$.refreshToken");
    var codigo = pedirCodigo();

    var respuesta = cambiar(codigo, NUEVA);

    assertThat(respuesta.getStatus()).isEqualTo(200);
    assertThat(renovar(antes).getStatus()).isEqualTo(401);
    assertThat(renovar(leer(respuesta, "$.refreshToken")).getStatus()).isEqualTo(200);
    assertThat(entrar(CLAVE).getStatus()).isEqualTo(401);
    assertThat(entrar(NUEVA).getStatus()).isEqualTo(200);
  }

  @Test
  void rf24_1_laRespuestaEsLaMismaExistaONoLaCuenta() throws Exception {
    registrar();
    var conCuenta = pedir(correo);
    var sinCuenta = pedir("nadie" + correo);
    assertThat(conCuenta.getStatus()).isEqualTo(202);
    assertThat(sinCuenta.getStatus()).isEqualTo(202);
    assertThat(sinCuenta.getContentAsString()).isEqualTo(conCuenta.getContentAsString());
    esperarCartas(correo, 1);
    assertThat(buzon.de("nadie" + correo)).isEmpty();
  }

  @Test
  void rf24_4_todoCodigoQueNoSirveDaLaMismaRespuesta() throws Exception {
    registrar();
    var codigo = pedirCodigo();
    var incorrecto = cambiar(otro(codigo), NUEVA);
    comprobarError(incorrecto, 400, "CODE_INVALID");
    assertThat(cambiar(codigo, NUEVA).getStatus()).isEqualTo(200);

    var usado = cambiar(codigo, NUEVA);
    var sinCuenta = cambiar("nadie" + correo, codigo, NUEVA);
    var sinCodigo = cambiar(null, NUEVA);
    assertThat(List.of(usado, sinCuenta, sinCodigo))
        .allSatisfy(r -> {
          assertThat(r.getStatus()).isEqualTo(400);
          assertThat(r.getContentAsString()).isEqualTo(incorrecto.getContentAsString());
        });
  }

  @Test
  void rf24_2_unCodigoVencidoNoSirve() throws Exception {
    registrar();
    var codigo = pedirCodigo();
    jdbc.sql(
            """
            update password_resets set expires_at = now() - interval '1 second'
            where user_id = (select id from users where email = ?)
            """)
        .param(correo)
        .update();
    comprobarError(cambiar(codigo, NUEVA), 400, "CODE_INVALID");
    assertThat(entrar(CLAVE).getStatus()).isEqualTo(200);
  }

  @Test
  void rf24_2_pedirOtroCodigoAnulaElAnterior() throws Exception {
    registrar();
    var primero = pedirCodigo();
    pedir(correo);
    var segundo = esperarCartas(correo, 2).get(1).codigo();
    if (!primero.equals(segundo)) {
      comprobarError(cambiar(primero, NUEVA), 400, "CODE_INVALID");
    }
    assertThat(cambiar(segundo, NUEVA).getStatus()).isEqualTo(200);
  }

  @Test
  void rf24_2_cincoFallosALaVezAnulanElCodigo() throws Exception {
    registrar();
    var codigo = pedirCodigo();
    try (var hilos = Executors.newFixedThreadPool(5)) {
      var intentos = new ArrayList<Callable<MockHttpServletResponse>>();
      for (int i = 0; i < 5; i++) {
        intentos.add(() -> cambiar(otro(codigo), NUEVA));
      }
      for (var intento : hilos.invokeAll(intentos)) {
        assertThat(intento.get().getStatus()).isEqualTo(400);
      }
    }
    comprobarError(cambiar(codigo, NUEVA), 400, "CODE_INVALID");
  }

  @Test
  void rf24_2_dosUsosALaVezSoloCambianUnaVez() throws Exception {
    registrar();
    var codigo = pedirCodigo();
    try (var hilos = Executors.newFixedThreadPool(2)) {
      Callable<MockHttpServletResponse> uso = () -> cambiar(codigo, NUEVA);
      var estados = new ArrayList<Integer>();
      for (var intento : hilos.invokeAll(List.of(uso, uso))) {
        estados.add(intento.get().getStatus());
      }
      assertThat(estados).containsExactlyInAnyOrder(200, 400);
    }
  }

  @Test
  void rf24_3_unaContrasenaCortaNoGastaElCodigo() throws Exception {
    registrar();
    var codigo = pedirCodigo();
    comprobarError(cambiar(codigo, "corta"), 400, "INVALID_PASSWORD");
    assertThat(cambiar(codigo, NUEVA).getStatus()).isEqualTo(200);
  }

  @Test
  void rf24_5_elCuartoCodigoEnUnaHoraSeRechazaExistaONoLaCuenta() throws Exception {
    registrar();
    for (var email : List.of(correo, "nadie" + correo)) {
      for (int i = 0; i < 3; i++) {
        assertThat(pedir(email).getStatus()).isEqualTo(202);
      }
      comprobarError(pedir(email.toUpperCase()), 429, "RATE_LIMITED");
    }
  }

  @Test
  void rf24_6_unaCuentaSoloDeGoogleRecibeUnAvisoSinCodigo() throws Exception {
    var token = google.token(UUID.randomUUID().toString(), correo);
    assertThat(
            enviar(
                    "/auth/google",
                    "{\"idToken\":\"%s\",\"timeZone\":\"America/La_Paz\"}".formatted(token))
                .getStatus())
        .isEqualTo(200);
    pedir(correo);
    assertThat(esperarCartas(correo, 1)).containsExactly(new Carta(correo, null));
    comprobarError(cambiar("000000", NUEVA), 400, "CODE_INVALID");
  }

  @Test
  void rf24_1_sinServicioDeCorreoLoDice() throws Exception {
    buzon.disponible = false;
    comprobarError(pedir(correo), 503, "MAIL_UNAVAILABLE");
  }

  @Test
  void rf24_1_unCorreoMalEscritoTieneSuCodigo() throws Exception {
    comprobarError(pedir("no-es-correo"), 400, "INVALID_EMAIL");
  }

  @Test
  void rnf12_losRegistrosNoContienenElCorreoNiElCodigo(CapturedOutput salida) throws Exception {
    registrar();
    var codigo = pedirCodigo();
    cambiar(otro(codigo), NUEVA);
    buzon.falla = true;
    assertThat(pedir(correo).getStatus()).isEqualTo(202);
    esperar(() -> salida.getAll().contains("No se pudo enviar un correo"));
    assertThat(salida.getAll()).doesNotContain(correo, codigo, NUEVA);
  }

  private static String otro(String codigo) {
    return codigo.equals("111111") ? "222222" : "111111";
  }

  private String pedirCodigo() throws Exception {
    assertThat(pedir(correo).getStatus()).isEqualTo(202);
    return esperarCartas(correo, 1).getFirst().codigo();
  }

  /** El correo sale después de responder. */
  private List<Carta> esperarCartas(String email, int cantidad) throws Exception {
    esperar(() -> buzon.de(email).size() >= cantidad);
    return buzon.de(email);
  }

  private static void esperar(Callable<Boolean> condicion) throws Exception {
    var limite = Instant.now().plus(Duration.ofSeconds(10));
    while (!condicion.call()) {
      assertThat(Instant.now()).as("tiempo de espera").isBefore(limite);
      Thread.sleep(20);
    }
  }

  private MockHttpServletResponse registrar() throws Exception {
    return enviar(
        "/auth/register",
        "{\"email\":\"%s\",\"password\":\"%s\",\"timeZone\":\"America/La_Paz\"}"
            .formatted(correo, CLAVE));
  }

  private MockHttpServletResponse entrar(String password) throws Exception {
    return enviar(
        "/auth/login", "{\"email\":\"%s\",\"password\":\"%s\"}".formatted(correo, password));
  }

  private MockHttpServletResponse renovar(String token) throws Exception {
    return enviar("/auth/refresh", "{\"refreshToken\":\"%s\"}".formatted(token));
  }

  private MockHttpServletResponse pedir(String email) throws Exception {
    return enviar("/auth/password/forgot", "{\"email\":\"%s\"}".formatted(email));
  }

  private MockHttpServletResponse cambiar(String codigo, String password) throws Exception {
    return cambiar(correo, codigo, password);
  }

  private MockHttpServletResponse cambiar(String email, String codigo, String password)
      throws Exception {
    var valor = codigo == null ? "null" : "\"" + codigo + "\"";
    return enviar(
        "/auth/password/reset",
        "{\"email\":\"%s\",\"code\":%s,\"password\":\"%s\"}".formatted(email, valor, password));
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
    assertThat(leer(respuesta, "$.code")).isEqualTo(codigo);
  }

  private static String leer(MockHttpServletResponse respuesta, String ruta) throws Exception {
    return JsonPath.read(respuesta.getContentAsString(), ruta);
  }
}

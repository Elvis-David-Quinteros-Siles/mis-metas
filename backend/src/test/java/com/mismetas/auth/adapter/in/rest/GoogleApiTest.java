package com.mismetas.auth.adapter.in.rest;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;

import com.jayway.jsonpath.JsonPath;
import com.mismetas.GoogleDePrueba;
import com.mismetas.IntegrationTest;
import com.nimbusds.jwt.JWTClaimsSet;
import java.time.Instant;
import java.util.ArrayList;
import java.util.Date;
import java.util.UUID;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.system.CapturedOutput;
import org.springframework.boot.test.system.OutputCaptureExtension;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.mock.web.MockHttpServletResponse;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

@IntegrationTest
@ExtendWith(OutputCaptureExtension.class)
class GoogleApiTest {

  private static final String CLAVE = "una clave larga";

  @Autowired MockMvc mvc;
  @Autowired JdbcClient jdbc;
  @Autowired GoogleDePrueba google;

  private final String persona = "g-" + UUID.randomUUID();
  private final String correo = "g" + UUID.randomUUID() + "@gmail.com";
  private final String ip =
      "10.3." + (int) (Math.random() * 250) + "." + (int) (Math.random() * 250);

  @Test
  void rf01_8_laPrimeraVezCreaLaCuentaYDespuesEntraEnLaMisma() throws Exception {
    var primera = entrar(google.token(persona, correo));
    assertThat(primera.getStatus()).isEqualTo(200);
    assertThat(leer(primera, "$.refreshToken")).isNotBlank();
    var cuenta = yo(primera);
    assertThat(leer(cuenta, "$.data.me.email")).isEqualTo(correo);
    assertThat(leer(cuenta, "$.data.me.timeZone")).isEqualTo("America/La_Paz");

    var segunda = entrar(google.token(persona, correo));
    assertThat(id(segunda)).isEqualTo(id(primera));
  }

  @Test
  void rf01_8_laCuentaSeReconocePorElIdentificadorYNoPorElCorreo() throws Exception {
    var primera = entrar(google.token(persona, correo));
    var conOtroCorreo = entrar(google.token(persona, "nuevo" + correo));
    assertThat(id(conOtroCorreo)).isEqualTo(id(primera));

    var otraPersona = entrar(google.token("otra-" + persona, correo));
    comprobarError(otraPersona, 409, "LINK_REQUIRED");
  }

  @Test
  void rf01_8_seRechazaUnTokenQueNoEsDeGoogleParaEstaApp() throws Exception {
    var ayer = Date.from(Instant.now().minusSeconds(86_400));
    var antes = Date.from(Instant.now().minusSeconds(3600));
    for (JWTClaimsSet datos :
        new JWTClaimsSet[] {
          datos().audience("otra-app").build(),
          datos().issuer("https://otro.example").build(),
          datos().issueTime(ayer).expirationTime(antes).build(),
          datos().expirationTime(null).build(),
          datos().claim("email_verified", false).build(),
          datos().claim("email_verified", null).build(),
          datos().claim("email", null).build(),
          datos().subject(null).build()
        }) {
      comprobarError(entrar(google.firmar(datos)), 401, "GOOGLE_REJECTED");
    }
    comprobarError(entrar(google.falsificar(datos().build())), 401, "GOOGLE_REJECTED");
    comprobarError(entrar("no es un token"), 401, "GOOGLE_REJECTED");
    comprobarError(enviar(post("/auth/google"), "{}"), 401, "GOOGLE_REJECTED");
    assertThat(cuentas()).isZero();
  }

  @Test
  void rf01_8_unTokenDeGoogleNoSirveComoTokenDeLaApp() throws Exception {
    assertThat(yo(google.token(persona, correo)).getStatus()).isEqualTo(401);
  }

  @Test
  void rf01_9_uneUnaCuentaConContrasenaSoloSiSeEscribeLaContrasena() throws Exception {
    var original = registrar();
    var token = google.token(persona, correo.toUpperCase());

    comprobarError(entrar(token), 409, "LINK_REQUIRED");
    comprobarError(unir(token, "otra clave larga"), 401, "INVALID_CREDENTIALS");
    comprobarError(entrar(token), 409, "LINK_REQUIRED");

    var unida = unir(token, CLAVE);
    assertThat(unida.getStatus()).isEqualTo(200);
    assertThat(id(unida)).isEqualTo(id(original));
    assertThat(id(entrar(token))).isEqualTo(id(original));
    assertThat(entrarConClave().getStatus()).isEqualTo(200);
  }

  @Test
  void rf01_9_dosEntradasALaVezCreanUnaSolaCuenta() throws Exception {
    var token = google.token(persona, correo);
    var salida = new CountDownLatch(1);
    try (var hilos = Executors.newFixedThreadPool(6)) {
      var respuestas = new ArrayList<Future<MockHttpServletResponse>>();
      for (int i = 0; i < 6; i++) {
        respuestas.add(
            hilos.submit(() -> {
              salida.await();
              return entrar(token);
            }));
      }
      salida.countDown();
      for (var respuesta : respuestas) {
        assertThat(respuesta.get().getStatus()).isEqualTo(200);
      }
    }
    assertThat(cuentas()).isEqualTo(1);
  }

  @Test
  void rf01_2_unaCuentaSoloDeGoogleNoTieneContrasena() throws Exception {
    entrar(google.token(persona, correo));
    comprobarError(entrarConClave(), 401, "INVALID_CREDENTIALS");
    comprobarError(registrar(), 409, "EMAIL_TAKEN");
  }

  @Test
  void rf01_10_seBorraConfirmandoConLaMismaCuentaDeGoogle() throws Exception {
    var sesion = entrar(google.token(persona, correo));
    assertThat(borrar(sesion, google.token("otra-" + persona, correo))).isFalse();
    assertThat(borrar(sesion, google.falsificar(datos().build()))).isFalse();
    assertThat(borrarSinConfirmar(sesion)).isFalse();
    assertThat(cuentas()).isEqualTo(1);

    assertThat(borrar(sesion, google.token(persona, correo))).isTrue();
    assertThat(cuentas()).isZero();
  }

  @Test
  void rf01_10_unaCuentaSinUnirNoSeBorraConGoogle() throws Exception {
    var sesion = registrar();
    assertThat(borrar(sesion, google.token(persona, correo))).isFalse();
    assertThat(cuentas()).isEqualTo(1);
  }

  @Test
  void rnf05_losRegistrosDelSistemaNoContienenDatosDeGoogle(CapturedOutput salida)
      throws Exception {
    var token = google.token(persona, correo);
    entrar(token);
    entrar(google.falsificar(datos().build()));
    entrar(google.token("otra-" + persona, correo));
    assertThat(salida.getAll()).doesNotContain(correo, persona, token);
  }

  private JWTClaimsSet.Builder datos() {
    return GoogleDePrueba.datos(persona, correo);
  }

  private MockHttpServletResponse registrar() throws Exception {
    return enviar(
        post("/auth/register"),
        "{\"email\":\"%s\",\"password\":\"%s\",\"timeZone\":\"Europe/Madrid\"}"
            .formatted(correo, CLAVE));
  }

  private MockHttpServletResponse entrarConClave() throws Exception {
    return enviar(
        post("/auth/login"), "{\"email\":\"%s\",\"password\":\"%s\"}".formatted(correo, CLAVE));
  }

  private MockHttpServletResponse entrar(String token) throws Exception {
    return enviar(
        post("/auth/google"),
        "{\"idToken\":\"%s\",\"timeZone\":\"America/La_Paz\"}".formatted(token));
  }

  private MockHttpServletResponse unir(String token, String clave) throws Exception {
    return enviar(
        post("/auth/google"),
        "{\"idToken\":\"%s\",\"timeZone\":\"America/La_Paz\",\"password\":\"%s\"}"
            .formatted(token, clave));
  }

  private boolean borrar(MockHttpServletResponse sesion, String token) throws Exception {
    return JsonPath.read(
        graphql(sesion, "mutation { deleteAccount(googleToken: \\\"" + token + "\\\") }")
            .getContentAsString(),
        "$.data.deleteAccount");
  }

  private boolean borrarSinConfirmar(MockHttpServletResponse sesion) throws Exception {
    return JsonPath.read(
        graphql(sesion, "mutation { deleteAccount }").getContentAsString(), "$.data.deleteAccount");
  }

  private String id(MockHttpServletResponse sesion) throws Exception {
    return leer(yo(sesion), "$.data.me.id");
  }

  private MockHttpServletResponse yo(MockHttpServletResponse sesion) throws Exception {
    return yo(leer(sesion, "$.accessToken"));
  }

  private MockHttpServletResponse yo(String acceso) throws Exception {
    return enviar(
        post("/graphql").header("Authorization", "Bearer " + acceso),
        "{\"query\":\"{ me { id email timeZone } }\"}");
  }

  private MockHttpServletResponse graphql(MockHttpServletResponse sesion, String consulta)
      throws Exception {
    return enviar(
        post("/graphql").header("Authorization", "Bearer " + leer(sesion, "$.accessToken")),
        "{\"query\":\"" + consulta + "\"}");
  }

  private int cuentas() {
    return jdbc.sql("select count(*) from users where email = ?")
        .param(correo)
        .query(Integer.class)
        .single();
  }

  private MockHttpServletResponse enviar(MockHttpServletRequestBuilder ruta, String cuerpo)
      throws Exception {
    return mvc.perform(
            ruta.contentType(MediaType.APPLICATION_JSON)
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

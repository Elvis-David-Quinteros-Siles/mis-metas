package com.mismetas.shared;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;

import com.mismetas.IntegrationTest;
import com.nimbusds.jose.jwk.Curve;
import com.nimbusds.jose.jwk.JWKSet;
import com.nimbusds.jose.jwk.gen.ECKeyGenerator;
import com.nimbusds.jose.jwk.source.ImmutableJWKSet;
import com.nimbusds.jose.proc.SecurityContext;
import java.time.Instant;
import java.util.List;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.security.oauth2.jose.jws.SignatureAlgorithm;
import org.springframework.security.oauth2.jwt.JwsHeader;
import org.springframework.security.oauth2.jwt.JwtClaimsSet;
import org.springframework.security.oauth2.jwt.JwtEncoder;
import org.springframework.security.oauth2.jwt.JwtEncoderParameters;
import org.springframework.security.oauth2.jwt.NimbusJwtEncoder;
import org.springframework.test.web.servlet.MockMvc;

@IntegrationTest
class SecurityTest {

  private static final Instant AHORA = Instant.now();

  @Autowired MockMvc mvc;
  @Autowired JwtEncoder firma;
  @Autowired JdbcClient jdbc;

  private final UUID cuenta = UUID.randomUUID();

  @BeforeEach
  void crearCuenta() {
    jdbc.sql("insert into users (id, email, password_hash, time_zone) values (?, ?, 'x', 'UTC')")
        .params(cuenta, cuenta + "@ejemplo.com")
        .update();
  }

  @Test
  void rf01_unTokenValidoPasa() throws Exception {
    assertThat(graphql(token(firma, "mis-metas", "mis-metas-app", AHORA))).isEqualTo(200);
  }

  @Test
  void rf01_sinTokenSeRechaza() throws Exception {
    assertThat(mvc.perform(post("/graphql")).andReturn().getResponse().getStatus()).isEqualTo(401);
  }

  @Test
  void rf01_tokenVencidoSeRechaza() throws Exception {
    var hace20Minutos = AHORA.minusSeconds(20 * 60);
    assertThat(graphql(token(firma, "mis-metas", "mis-metas-app", hace20Minutos))).isEqualTo(401);
  }

  @Test
  void rf01_tokenDeOtroEmisorODestinatarioSeRechaza() throws Exception {
    assertThat(graphql(token(firma, "otro", "mis-metas-app", AHORA))).isEqualTo(401);
    assertThat(graphql(token(firma, "mis-metas", "otra-app", AHORA))).isEqualTo(401);
  }

  @Test
  void rf01_firmaFalsaSeRechaza() throws Exception {
    var ajena = new ECKeyGenerator(Curve.P_256).generate();
    var firmaAjena = new NimbusJwtEncoder(new ImmutableJWKSet<SecurityContext>(new JWKSet(ajena)));
    assertThat(graphql(token(firmaAjena, "mis-metas", "mis-metas-app", AHORA))).isEqualTo(401);
    assertThat(graphql("esto.no.es")).isEqualTo(401);
  }

  @Test
  void rf01_unaRutaDesconocidaSeDeniegaTambienConToken() throws Exception {
    assertThat(mvc.perform(get("/otra")).andReturn().getResponse().getStatus()).isEqualTo(401);
    var valido = token(firma, "mis-metas", "mis-metas-app", AHORA);
    var respuesta =
        mvc.perform(get("/otra").header("Authorization", "Bearer " + valido)).andReturn();
    assertThat(respuesta.getResponse().getStatus()).isEqualTo(403);
  }

  private int graphql(String token) throws Exception {
    return mvc.perform(
            post("/graphql")
                .header("Authorization", "Bearer " + token)
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"query\":\"{ me { id } }\"}"))
        .andReturn()
        .getResponse()
        .getStatus();
  }

  private String token(JwtEncoder firma, String emisor, String destinatario, Instant emitido) {
    var datos =
        JwtClaimsSet.builder()
            .subject(cuenta.toString())
            .issuer(emisor)
            .audience(List.of(destinatario))
            .issuedAt(emitido)
            .expiresAt(emitido.plusSeconds(15 * 60))
            .id(UUID.randomUUID().toString())
            .build();
    var cabecera = JwsHeader.with(SignatureAlgorithm.ES256).build();
    return firma.encode(JwtEncoderParameters.from(cabecera, datos)).getTokenValue();
  }
}

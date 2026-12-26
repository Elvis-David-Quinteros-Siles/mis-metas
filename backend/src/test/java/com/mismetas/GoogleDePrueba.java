package com.mismetas;

import com.nimbusds.jose.JOSEException;
import com.nimbusds.jose.JWSAlgorithm;
import com.nimbusds.jose.JWSHeader;
import com.nimbusds.jose.crypto.RSASSASigner;
import com.nimbusds.jose.jwk.JWKSet;
import com.nimbusds.jose.jwk.RSAKey;
import com.nimbusds.jose.jwk.gen.RSAKeyGenerator;
import com.nimbusds.jwt.JWTClaimsSet;
import com.nimbusds.jwt.SignedJWT;
import com.sun.net.httpserver.HttpServer;
import java.io.IOException;
import java.net.InetAddress;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.util.Date;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.context.annotation.Bean;
import org.springframework.test.context.DynamicPropertyRegistrar;

/** Hace de Google: publica sus claves en este equipo y firma tokens como los suyos. */
@TestConfiguration(proxyBeanMethods = false)
public class GoogleDePrueba {

  public static final String CLIENTE = "app-de-prueba.apps.googleusercontent.com";

  private final RSAKey clave = nuevaClave("google-1");
  private final RSAKey otraClave = nuevaClave("google-1");

  @Bean(destroyMethod = "")
  GoogleDePrueba google() {
    return this;
  }

  @Bean
  DynamicPropertyRegistrar direccionDeGoogle() throws IOException {
    var servidor = HttpServer.create(new InetSocketAddress(InetAddress.getLoopbackAddress(), 0), 0);
    var claves = new JWKSet(clave.toPublicJWK()).toString().getBytes(StandardCharsets.UTF_8);
    servidor.createContext(
        "/claves",
        peticion -> {
          peticion.getResponseHeaders().add("Content-Type", "application/json");
          peticion.sendResponseHeaders(200, claves.length);
          try (var cuerpo = peticion.getResponseBody()) {
            cuerpo.write(claves);
          }
        });
    servidor.start();
    var direccion = "http://127.0.0.1:" + servidor.getAddress().getPort() + "/claves";
    return registro -> {
      registro.add("mismetas.google.client-id", () -> CLIENTE);
      registro.add("mismetas.google.keys-url", () -> direccion);
    };
  }

  public static JWTClaimsSet.Builder datos(String identificador, String correo) {
    return new JWTClaimsSet.Builder()
        .issuer("https://accounts.google.com")
        .audience(CLIENTE)
        .subject(identificador)
        .claim("email", correo)
        .claim("email_verified", true)
        .issueTime(Date.from(Instant.now()))
        .expirationTime(Date.from(Instant.now().plusSeconds(3600)));
  }

  public String token(String identificador, String correo) {
    return firmar(datos(identificador, correo).build());
  }

  public String firmar(JWTClaimsSet datos) {
    return firmar(datos, clave);
  }

  /** Misma forma e identificador de clave, pero sin la clave verdadera. */
  public String falsificar(JWTClaimsSet datos) {
    return firmar(datos, otraClave);
  }

  private static String firmar(JWTClaimsSet datos, RSAKey clave) {
    try {
      var token =
          new SignedJWT(
              new JWSHeader.Builder(JWSAlgorithm.RS256).keyID(clave.getKeyID()).build(), datos);
      token.sign(new RSASSASigner(clave));
      return token.serialize();
    } catch (JOSEException e) {
      throw new IllegalStateException(e);
    }
  }

  private static RSAKey nuevaClave(String id) {
    try {
      return new RSAKeyGenerator(2048).keyID(id).generate();
    } catch (JOSEException e) {
      throw new IllegalStateException(e);
    }
  }
}

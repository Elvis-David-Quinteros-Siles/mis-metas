package com.mismetas.auth.adapter.out.google;

import com.mismetas.auth.application.port.in.GoogleUnavailableException;
import com.mismetas.auth.application.port.out.GoogleIdentityPort;
import com.mismetas.auth.domain.Email;
import com.mismetas.auth.domain.GoogleIdentity;
import com.mismetas.auth.domain.InvalidEmailException;
import com.nimbusds.jose.JWSAlgorithm;
import com.nimbusds.jose.jwk.source.JWKSourceBuilder;
import com.nimbusds.jose.proc.JWSVerificationKeySelector;
import com.nimbusds.jose.proc.SecurityContext;
import com.nimbusds.jose.util.DefaultResourceRetriever;
import com.nimbusds.jwt.proc.DefaultJWTProcessor;
import java.net.MalformedURLException;
import java.net.URL;
import java.util.List;
import java.util.Optional;
import java.util.Set;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.security.oauth2.core.DelegatingOAuth2TokenValidator;
import org.springframework.security.oauth2.jwt.BadJwtException;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtClaimNames;
import org.springframework.security.oauth2.jwt.JwtClaimValidator;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.jwt.JwtException;
import org.springframework.security.oauth2.jwt.JwtTimestampValidator;
import org.springframework.security.oauth2.jwt.NimbusJwtDecoder;
import org.springframework.stereotype.Component;

/**
 * Comprueba los tokens de identidad de Google con sus claves públicas. El decodificador no es un
 * bean: el único de la aplicación es el de sus propios tokens.
 */
@Component
@EnableConfigurationProperties(GoogleProperties.class)
class GoogleIdTokens implements GoogleIdentityPort {

  private static final Set<String> ISSUERS =
      Set.of("https://accounts.google.com", "accounts.google.com");
  private static final int TIMEOUT_MS = 5000;
  private static final int MAX_BYTES = 100_000;

  private final String clientId;
  private final JwtDecoder decoder;

  GoogleIdTokens(GoogleProperties properties) {
    this.clientId = properties.clientId();
    this.decoder = decoder(properties);
  }

  @Override
  public Optional<GoogleIdentity> verify(String idToken) {
    if (clientId == null || clientId.isBlank()) {
      throw new GoogleUnavailableException();
    }
    if (idToken == null) {
      return Optional.empty();
    }
    try {
      var token = decoder.decode(idToken);
      return Optional.of(
          new GoogleIdentity(token.getSubject(), new Email(token.getClaimAsString("email"))));
    } catch (BadJwtException | InvalidEmailException e) {
      return Optional.empty();
    } catch (JwtException e) {
      // No se pudieron leer las claves de Google.
      throw new GoogleUnavailableException();
    }
  }

  private static JwtDecoder decoder(GoogleProperties properties) {
    var keys =
        JWKSourceBuilder.<SecurityContext>create(
                url(properties), new DefaultResourceRetriever(TIMEOUT_MS, TIMEOUT_MS, MAX_BYTES))
            .retrying(true)
            .build();
    var processor = new DefaultJWTProcessor<SecurityContext>();
    processor.setJWSKeySelector(new JWSVerificationKeySelector<>(JWSAlgorithm.RS256, keys));
    // Las fechas, el emisor y el destinatario se validan abajo.
    processor.setJWTClaimsSetVerifier((claims, context) -> {});
    var decoder = new NimbusJwtDecoder(processor);
    decoder.setJwtValidator(
        new DelegatingOAuth2TokenValidator<Jwt>(
            new JwtTimestampValidator(),
            new JwtClaimValidator<Object>(JwtClaimNames.EXP, exp -> exp != null),
            new JwtClaimValidator<Object>(
                JwtClaimNames.ISS, iss -> iss != null && ISSUERS.contains(iss.toString())),
            new JwtClaimValidator<List<String>>(
                JwtClaimNames.AUD, aud -> aud != null && aud.contains(properties.clientId())),
            new JwtClaimValidator<String>(JwtClaimNames.SUB, sub -> sub != null && !sub.isBlank()),
            new JwtClaimValidator<Boolean>("email_verified", Boolean.TRUE::equals)));
    return decoder;
  }

  private static URL url(GoogleProperties properties) {
    try {
      return properties.keysUrl().toURL();
    } catch (MalformedURLException e) {
      throw new IllegalStateException(e);
    }
  }
}

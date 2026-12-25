package com.mismetas.auth.adapter.out.token;

import com.mismetas.auth.application.port.out.AccessTokenPort;
import com.mismetas.shared.application.port.out.IdGeneratorPort;
import com.mismetas.shared.security.JwtProperties;
import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.UUID;
import org.springframework.security.oauth2.jose.jws.SignatureAlgorithm;
import org.springframework.security.oauth2.jwt.JwsHeader;
import org.springframework.security.oauth2.jwt.JwtClaimsSet;
import org.springframework.security.oauth2.jwt.JwtEncoder;
import org.springframework.security.oauth2.jwt.JwtEncoderParameters;
import org.springframework.stereotype.Component;

@Component
class JwtAccessTokens implements AccessTokenPort {

  private static final Duration LIFETIME = Duration.ofMinutes(15);

  private final JwtEncoder encoder;
  private final JwtProperties properties;
  private final IdGeneratorPort ids;

  JwtAccessTokens(JwtEncoder encoder, JwtProperties properties, IdGeneratorPort ids) {
    this.encoder = encoder;
    this.properties = properties;
    this.ids = ids;
  }

  @Override
  public AccessToken issue(UUID userId, Instant issuedAt) {
    var expiresAt = issuedAt.plus(LIFETIME);
    var claims =
        JwtClaimsSet.builder()
            .subject(userId.toString())
            .issuer(properties.issuer())
            .audience(List.of(properties.audience()))
            .issuedAt(issuedAt)
            .expiresAt(expiresAt)
            .id(ids.newId().toString())
            .build();
    var header = JwsHeader.with(SignatureAlgorithm.ES256).build();
    var token = encoder.encode(JwtEncoderParameters.from(header, claims));
    return new AccessToken(token.getTokenValue(), expiresAt);
  }
}

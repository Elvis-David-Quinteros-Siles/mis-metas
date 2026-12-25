package com.mismetas.shared.security;

import com.nimbusds.jose.JWSAlgorithm;
import com.nimbusds.jose.jwk.Curve;
import com.nimbusds.jose.jwk.ECKey;
import com.nimbusds.jose.jwk.JWKSet;
import com.nimbusds.jose.jwk.source.ImmutableJWKSet;
import com.nimbusds.jose.proc.JWSVerificationKeySelector;
import com.nimbusds.jose.proc.SecurityContext;
import com.nimbusds.jwt.proc.DefaultJWTProcessor;
import java.security.GeneralSecurityException;
import java.security.KeyFactory;
import java.security.interfaces.ECPrivateKey;
import java.security.interfaces.ECPublicKey;
import java.security.spec.ECPoint;
import java.security.spec.ECPublicKeySpec;
import java.security.spec.PKCS8EncodedKeySpec;
import java.util.Base64;
import java.util.List;
import org.bouncycastle.asn1.x9.ECNamedCurveTable;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.oauth2.core.DelegatingOAuth2TokenValidator;
import org.springframework.security.oauth2.jwt.JwtClaimNames;
import org.springframework.security.oauth2.jwt.JwtClaimValidator;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.jwt.JwtEncoder;
import org.springframework.security.oauth2.jwt.JwtValidators;
import org.springframework.security.oauth2.jwt.NimbusJwtDecoder;
import org.springframework.security.oauth2.jwt.NimbusJwtEncoder;

@Configuration(proxyBeanMethods = false)
@EnableConfigurationProperties(JwtProperties.class)
class JwtConfiguration {

  @Bean
  ECKey jwtKey(JwtProperties properties) {
    try {
      var bytes = Base64.getDecoder().decode(properties.privateKey());
      var factory = KeyFactory.getInstance("EC");
      var privateKey = (ECPrivateKey) factory.generatePrivate(new PKCS8EncodedKeySpec(bytes));
      return new ECKey.Builder(Curve.P_256, publicKeyOf(privateKey, factory))
          .privateKey(privateKey)
          .build();
    } catch (GeneralSecurityException | RuntimeException e) {
      // Sin la causa: podría incluir parte de la clave.
      throw new IllegalStateException(
          "MISMETAS_JWT_PRIVATE_KEY debe ser una clave P-256 en PKCS#8 y base64");
    }
  }

  @Bean
  JwtEncoder jwtEncoder(ECKey jwtKey) {
    return new NimbusJwtEncoder(new ImmutableJWKSet<SecurityContext>(new JWKSet(jwtKey)));
  }

  @Bean
  JwtDecoder jwtDecoder(ECKey jwtKey, JwtProperties properties) {
    var processor = new DefaultJWTProcessor<SecurityContext>();
    processor.setJWSKeySelector(
        new JWSVerificationKeySelector<>(
            JWSAlgorithm.ES256, new ImmutableJWKSet<>(new JWKSet(jwtKey.toPublicJWK()))));
    // Las fechas, el emisor y el destinatario se validan abajo.
    processor.setJWTClaimsSetVerifier((claims, context) -> {});
    var decoder = new NimbusJwtDecoder(processor);
    var audience =
        new JwtClaimValidator<List<String>>(
            JwtClaimNames.AUD, aud -> aud != null && aud.contains(properties.audience()));
    decoder.setJwtValidator(
        new DelegatingOAuth2TokenValidator<>(
            JwtValidators.createDefaultWithIssuer(properties.issuer()), audience));
    return decoder;
  }

  private static ECPublicKey publicKeyOf(ECPrivateKey privateKey, KeyFactory factory)
      throws GeneralSecurityException {
    var point = ECNamedCurveTable.getByName("P-256").getG().multiply(privateKey.getS()).normalize();
    var publicPoint =
        new ECPoint(point.getAffineXCoord().toBigInteger(), point.getAffineYCoord().toBigInteger());
    return (ECPublicKey)
        factory.generatePublic(new ECPublicKeySpec(publicPoint, privateKey.getParams()));
  }
}

package com.mismetas.shared.security;

import org.springframework.boot.context.properties.ConfigurationProperties;

@ConfigurationProperties("mismetas.jwt")
public record JwtProperties(String privateKey, String issuer, String audience) {

  @Override
  public String toString() {
    return "JwtProperties[oculto]";
  }
}

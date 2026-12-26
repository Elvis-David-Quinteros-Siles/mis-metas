package com.mismetas.auth.domain;

/** Persona que Google ya identificó. El correo está verificado; {@code subject} nunca cambia. */
public record GoogleIdentity(String subject, Email email) {

  @Override
  public String toString() {
    return "GoogleIdentity[oculto]";
  }
}

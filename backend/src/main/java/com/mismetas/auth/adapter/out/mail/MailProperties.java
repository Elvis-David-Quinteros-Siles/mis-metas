package com.mismetas.auth.adapter.out.mail;

import org.springframework.boot.context.properties.ConfigurationProperties;

/** Cualquier servicio con SMTP (P-28). */
@ConfigurationProperties("mismetas.mail")
record MailProperties(
    Provider provider,
    String host,
    int port,
    Security security,
    String user,
    String password,
    String from) {

  enum Provider {
    OFF,
    SMTP
  }

  enum Security {
    /** Cifrado desde el inicio, normalmente en el puerto 465. */
    TLS,
    /** Cifrado obligatorio después de conectar, normalmente en el puerto 587. */
    STARTTLS,
    /** Solo para pruebas en el mismo equipo. */
    NONE
  }

  @Override
  public String toString() {
    return "MailProperties[" + provider + "]";
  }
}

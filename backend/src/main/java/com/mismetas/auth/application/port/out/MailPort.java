package com.mismetas.auth.application.port.out;

import com.mismetas.auth.domain.Email;

/** Si no se puede enviar, lanza una excepción que no contiene el correo ni el código. */
public interface MailPort {

  boolean isAvailable();

  void sendRecoveryCode(Email to, String code);

  /** Para una cuenta sin contraseña: explica que se entra con Google (RF-24.6). */
  void sendGoogleNotice(Email to);
}

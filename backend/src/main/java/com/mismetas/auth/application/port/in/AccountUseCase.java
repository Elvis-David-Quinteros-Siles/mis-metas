package com.mismetas.auth.application.port.in;

import com.mismetas.auth.domain.User;
import java.util.UUID;

public interface AccountUseCase {

  User account(UUID userId);

  User updateTimeZone(UUID userId, String timeZone);

  /** Borra la cuenta y todos sus datos. Devuelve falso si la contraseña no es correcta. */
  boolean deleteAccount(UUID userId, String password);
}

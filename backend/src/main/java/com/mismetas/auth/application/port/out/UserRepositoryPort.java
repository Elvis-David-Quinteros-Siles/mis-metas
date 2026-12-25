package com.mismetas.auth.application.port.out;

import com.mismetas.auth.domain.Email;
import com.mismetas.auth.domain.User;
import java.util.Optional;

public interface UserRepositoryPort {

  Optional<User> findByEmail(Email email);

  /** Devuelve falso, sin guardar nada, si el correo ya tiene cuenta. */
  boolean insertIfEmailFree(User user);
}

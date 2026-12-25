package com.mismetas.auth.application.port.out;

import com.mismetas.auth.domain.Email;
import com.mismetas.auth.domain.User;
import java.time.ZoneId;
import java.util.Optional;
import java.util.UUID;

public interface UserRepositoryPort {

  Optional<User> findByEmail(Email email);

  Optional<User> findById(UUID id);

  void updateTimeZone(UUID id, ZoneId timeZone);

  /** Borra también todo lo que pertenece a la persona. */
  void delete(UUID id);

  /** Devuelve falso, sin guardar nada, si el correo ya tiene cuenta. */
  boolean insertIfEmailFree(User user);
}

package com.mismetas.auth.adapter.out.persistence;

import com.mismetas.auth.application.port.out.UserRepositoryPort;
import com.mismetas.auth.domain.Email;
import com.mismetas.auth.domain.User;
import jakarta.persistence.EntityManager;
import java.util.Optional;
import org.springframework.stereotype.Repository;

@Repository
class JpaUserRepository implements UserRepositoryPort {

  private final EntityManager entities;

  JpaUserRepository(EntityManager entities) {
    this.entities = entities;
  }

  @Override
  public Optional<User> findByEmail(Email email) {
    return entities
        .createQuery("from UserEntity where lower(email) = :email", UserEntity.class)
        .setParameter("email", email.value())
        .getResultStream()
        .findFirst()
        .map(UserEntity::toDomain);
  }

  /**
   * Con {@code on conflict} un correo repetido no es un error de la base, que lo escribiría en los
   * registros del sistema (RNF-05).
   */
  @Override
  public boolean insertIfEmailFree(User user) {
    return entities
            .createNativeQuery(
                """
                insert into users (id, email, password_hash, time_zone)
                values (:id, :email, :passwordHash, :timeZone)
                on conflict do nothing
                """)
            .setParameter("id", user.id())
            .setParameter("email", user.email().value())
            .setParameter("passwordHash", user.passwordHash())
            .setParameter("timeZone", user.timeZone().getId())
            .executeUpdate()
        == 1;
  }
}

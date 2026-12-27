package com.mismetas.auth.adapter.out.persistence;

import com.mismetas.auth.application.port.out.UserRepositoryPort;
import com.mismetas.auth.domain.Email;
import com.mismetas.auth.domain.User;
import com.mismetas.shared.application.port.out.AccountExistsPort;
import com.mismetas.shared.application.port.out.UserTimeZonePort;
import jakarta.persistence.EntityManager;
import java.time.ZoneId;
import java.util.Optional;
import java.util.UUID;
import org.springframework.stereotype.Repository;

@Repository
class JpaUserRepository implements UserRepositoryPort, AccountExistsPort, UserTimeZonePort {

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

  @Override
  public Optional<User> findByGoogleSubject(String subject) {
    return entities
        .createQuery("from UserEntity where googleSubject = :subject", UserEntity.class)
        .setParameter("subject", subject)
        .getResultStream()
        .findFirst()
        .map(UserEntity::toDomain);
  }

  @Override
  public void linkGoogle(UUID id, String subject) {
    entities
        .createQuery("update UserEntity set googleSubject = :subject where id = :id")
        .setParameter("subject", subject)
        .setParameter("id", id)
        .executeUpdate();
  }

  @Override
  public Optional<User> findById(UUID id) {
    return Optional.ofNullable(entities.find(UserEntity.class, id)).map(UserEntity::toDomain);
  }

  @Override
  public boolean accountExists(UUID userId) {
    return entities
            .createQuery("select count(*) from UserEntity where id = :id", Long.class)
            .setParameter("id", userId)
            .getSingleResult()
        == 1;
  }

  @Override
  public ZoneId timeZone(UUID userId) {
    var zone =
        entities
            .createQuery("select timeZone from UserEntity where id = :id", String.class)
            .setParameter("id", userId)
            .getSingleResult();
    return ZoneId.of(zone);
  }

  @Override
  public void updatePassword(UUID id, String passwordHash) {
    entities
        .createQuery("update UserEntity set passwordHash = :hash where id = :id")
        .setParameter("hash", passwordHash)
        .setParameter("id", id)
        .executeUpdate();
  }

  @Override
  public void updateTimeZone(UUID id, ZoneId timeZone) {
    entities
        .createQuery("update UserEntity set timeZone = :zone where id = :id")
        .setParameter("zone", timeZone.getId())
        .setParameter("id", id)
        .executeUpdate();
  }

  @Override
  public void delete(UUID id) {
    entities
        .createQuery("delete from UserEntity where id = :id")
        .setParameter("id", id)
        .executeUpdate();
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
                insert into users (id, email, password_hash, google_subject, time_zone)
                values (:id, :email, cast(:passwordHash as text),
                        cast(:googleSubject as text), :timeZone)
                on conflict do nothing
                """)
            .setParameter("id", user.id())
            .setParameter("email", user.email().value())
            .setParameter("passwordHash", user.passwordHash())
            .setParameter("googleSubject", user.googleSubject())
            .setParameter("timeZone", user.timeZone().getId())
            .executeUpdate()
        == 1;
  }
}

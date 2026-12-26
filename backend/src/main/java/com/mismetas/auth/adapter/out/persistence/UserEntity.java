package com.mismetas.auth.adapter.out.persistence;

import com.mismetas.auth.domain.Email;
import com.mismetas.auth.domain.User;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.ZoneId;
import java.util.UUID;

@Entity
@Table(name = "users")
class UserEntity {

  @Id private UUID id;
  private String email;

  @Column(name = "password_hash")
  private String passwordHash;

  @Column(name = "google_subject")
  private String googleSubject;

  @Column(name = "time_zone")
  private String timeZone;

  protected UserEntity() {}

  User toDomain() {
    return new User(id, new Email(email), passwordHash, googleSubject, ZoneId.of(timeZone));
  }
}

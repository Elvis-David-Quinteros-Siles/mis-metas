package com.mismetas.auth.application.service;

import com.mismetas.auth.application.port.in.AccountNotFoundException;
import com.mismetas.auth.application.port.in.AccountUseCase;
import com.mismetas.auth.application.port.out.PasswordHasherPort;
import com.mismetas.auth.application.port.out.UserRepositoryPort;
import com.mismetas.auth.domain.GoogleIdentity;
import com.mismetas.auth.domain.User;
import java.util.UUID;
import org.springframework.transaction.annotation.Transactional;

public class AccountService implements AccountUseCase {

  private final UserRepositoryPort users;
  private final PasswordHasherPort hasher;

  public AccountService(UserRepositoryPort users, PasswordHasherPort hasher) {
    this.users = users;
    this.hasher = hasher;
  }

  @Override
  @Transactional(readOnly = true)
  public User account(UUID userId) {
    return users.findById(userId).orElseThrow(AccountNotFoundException::new);
  }

  @Override
  @Transactional
  public User updateTimeZone(UUID userId, String timeZone) {
    var user = users.findById(userId).orElseThrow(AccountNotFoundException::new);
    var updated =
        new User(
            user.id(),
            user.email(),
            user.passwordHash(),
            user.googleSubject(),
            TimeZones.parse(timeZone));
    users.updateTimeZone(updated.id(), updated.timeZone());
    return updated;
  }

  @Override
  @Transactional
  public boolean deleteAccount(UUID userId, String password) {
    var user = users.findById(userId).orElseThrow(AccountNotFoundException::new);
    if (password == null
        || user.passwordHash() == null
        || !hasher.matches(password, user.passwordHash())) {
      return false;
    }
    users.delete(userId);
    return true;
  }

  /** Falso si la identidad no es la que está unida a la cuenta. */
  @Transactional
  public boolean deleteWithGoogle(UUID userId, GoogleIdentity identity) {
    var user = users.findById(userId).orElseThrow(AccountNotFoundException::new);
    if (!identity.subject().equals(user.googleSubject())) {
      return false;
    }
    users.delete(userId);
    return true;
  }
}

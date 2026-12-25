package com.mismetas.auth.application.service;

import com.mismetas.auth.application.port.in.AuthTokens;
import com.mismetas.auth.application.port.in.EmailTakenException;
import com.mismetas.auth.application.port.in.InvalidTimeZoneException;
import com.mismetas.auth.application.port.in.LoginUseCase;
import com.mismetas.auth.application.port.in.LogoutUseCase;
import com.mismetas.auth.application.port.in.RefreshUseCase;
import com.mismetas.auth.application.port.in.RegisterUseCase;
import com.mismetas.auth.application.port.out.AccessTokenPort;
import com.mismetas.auth.application.port.out.PasswordHasherPort;
import com.mismetas.auth.application.port.out.RefreshSessionRepositoryPort;
import com.mismetas.auth.application.port.out.RefreshTokenPort;
import com.mismetas.auth.application.port.out.UserRepositoryPort;
import com.mismetas.auth.domain.Email;
import com.mismetas.auth.domain.InvalidEmailException;
import com.mismetas.auth.domain.InvalidPasswordException;
import com.mismetas.auth.domain.RawPassword;
import com.mismetas.auth.domain.RefreshSession;
import com.mismetas.auth.domain.User;
import com.mismetas.shared.application.port.out.ClockPort;
import com.mismetas.shared.application.port.out.IdGeneratorPort;
import java.time.Instant;
import java.time.ZoneId;
import java.util.Optional;
import java.util.UUID;
import org.springframework.transaction.annotation.Transactional;

public class AuthService implements RegisterUseCase, LoginUseCase, RefreshUseCase, LogoutUseCase {

  private final UserRepositoryPort users;
  private final RefreshSessionRepositoryPort sessions;
  private final PasswordHasherPort hasher;
  private final RefreshTokenPort refreshTokens;
  private final AccessTokenPort accessTokens;
  private final ClockPort clock;
  private final IdGeneratorPort ids;
  private final String unknownUserHash;

  public AuthService(
      UserRepositoryPort users,
      RefreshSessionRepositoryPort sessions,
      PasswordHasherPort hasher,
      RefreshTokenPort refreshTokens,
      AccessTokenPort accessTokens,
      ClockPort clock,
      IdGeneratorPort ids) {
    this.users = users;
    this.sessions = sessions;
    this.hasher = hasher;
    this.refreshTokens = refreshTokens;
    this.accessTokens = accessTokens;
    this.clock = clock;
    this.ids = ids;
    this.unknownUserHash = hasher.hash(refreshTokens.generate());
  }

  @Override
  @Transactional
  public AuthTokens register(String email, String password, String timeZone) {
    var validEmail = new Email(email);
    var validPassword = new RawPassword(password);
    var zone = parseZone(timeZone);
    var user = new User(ids.newId(), validEmail, hasher.hash(validPassword.value()), zone);
    if (!users.insertIfEmailFree(user)) {
      throw new EmailTakenException();
    }
    return startSession(user.id());
  }

  @Override
  @Transactional
  public Optional<AuthTokens> login(String email, String password) {
    Email validEmail;
    RawPassword validPassword;
    try {
      validEmail = new Email(email);
      validPassword = new RawPassword(password);
    } catch (InvalidEmailException | InvalidPasswordException e) {
      return Optional.empty();
    }
    var user = users.findByEmail(validEmail);
    // Sin cuenta también se calcula un hash: el tiempo de respuesta no revela si el correo existe.
    var hash = user.map(User::passwordHash).orElse(unknownUserHash);
    var matches = hasher.matches(validPassword.value(), hash);
    return matches ? user.map(u -> startSession(u.id())) : Optional.empty();
  }

  @Override
  @Transactional
  public Optional<AuthTokens> refresh(String refreshToken) {
    if (refreshToken == null) {
      return Optional.empty();
    }
    var found = sessions.lockByTokenHash(refreshTokens.hash(refreshToken));
    if (found.isEmpty()) {
      return Optional.empty();
    }
    var session = found.get();
    var successor = Optional.ofNullable(session.replacedById()).flatMap(sessions::lockById);
    var now = clock.now();
    return switch (session.evaluate(successor.orElse(null), now)) {
      case ROTATE -> Optional.of(rotate(session, now));
      case REPLACE_UNDELIVERED -> {
        sessions.update(successor.orElseThrow().revoked(now));
        yield Optional.of(rotate(session, now));
      }
      case REJECT -> Optional.empty();
      case REVOKE_FAMILY -> {
        sessions.revokeFamily(session.familyId(), now);
        yield Optional.empty();
      }
    };
  }

  @Override
  @Transactional
  public void logout(String refreshToken) {
    if (refreshToken == null) {
      return;
    }
    sessions
        .lockByTokenHash(refreshTokens.hash(refreshToken))
        .ifPresent(session -> sessions.revokeFamily(session.familyId(), clock.now()));
  }

  private AuthTokens startSession(UUID userId) {
    var now = clock.now();
    var token = refreshTokens.generate();
    sessions.insert(
        RefreshSession.start(ids.newId(), userId, ids.newId(), refreshTokens.hash(token), now));
    return tokens(userId, token, now);
  }

  private AuthTokens rotate(RefreshSession session, Instant now) {
    var token = refreshTokens.generate();
    var next = session.next(ids.newId(), refreshTokens.hash(token), now);
    sessions.insert(next);
    sessions.update(session.rotatedTo(next.id(), now));
    return tokens(session.userId(), token, now);
  }

  private AuthTokens tokens(UUID userId, String refreshToken, Instant now) {
    var access = accessTokens.issue(userId, now);
    return new AuthTokens(access.value(), access.expiresAt(), refreshToken);
  }

  private static ZoneId parseZone(String timeZone) {
    if (timeZone == null || !ZoneId.getAvailableZoneIds().contains(timeZone)) {
      throw new InvalidTimeZoneException();
    }
    return ZoneId.of(timeZone);
  }
}

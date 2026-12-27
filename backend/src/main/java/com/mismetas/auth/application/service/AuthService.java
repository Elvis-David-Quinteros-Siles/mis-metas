package com.mismetas.auth.application.service;

import com.mismetas.auth.application.port.in.AuthTokens;
import com.mismetas.auth.application.port.in.EmailTakenException;
import com.mismetas.auth.application.port.in.LinkRequiredException;
import com.mismetas.auth.application.port.in.LoginUseCase;
import com.mismetas.auth.application.port.in.LogoutUseCase;
import com.mismetas.auth.application.port.in.RefreshUseCase;
import com.mismetas.auth.application.port.in.RegisterUseCase;
import com.mismetas.auth.application.port.out.AccessTokenPort;
import com.mismetas.auth.application.port.out.PasswordHasherPort;
import com.mismetas.auth.application.port.out.PasswordResetRepositoryPort;
import com.mismetas.auth.application.port.out.RecoveryCodePort;
import com.mismetas.auth.application.port.out.RefreshSessionRepositoryPort;
import com.mismetas.auth.application.port.out.RefreshTokenPort;
import com.mismetas.auth.application.port.out.UserRepositoryPort;
import com.mismetas.auth.domain.Email;
import com.mismetas.auth.domain.GoogleIdentity;
import com.mismetas.auth.domain.InvalidEmailException;
import com.mismetas.auth.domain.InvalidPasswordException;
import com.mismetas.auth.domain.PasswordReset;
import com.mismetas.auth.domain.RawPassword;
import com.mismetas.auth.domain.RefreshSession;
import com.mismetas.auth.domain.User;
import com.mismetas.shared.application.port.out.ClockPort;
import com.mismetas.shared.application.port.out.IdGeneratorPort;
import java.time.Instant;
import java.util.Optional;
import java.util.UUID;
import org.springframework.transaction.annotation.Transactional;

public class AuthService implements RegisterUseCase, LoginUseCase, RefreshUseCase, LogoutUseCase {

  /** Qué se le puede enviar a quien pide recuperar su contraseña. */
  sealed interface Recovery {
    record WithCode(String code) implements Recovery {
      @Override
      public String toString() {
        return "WithCode[oculto]";
      }
    }

    record OnlyGoogle() implements Recovery {}

    record NoAccount() implements Recovery {}
  }

  private final UserRepositoryPort users;
  private final RefreshSessionRepositoryPort sessions;
  private final PasswordResetRepositoryPort resets;
  private final RecoveryCodePort recoveryCodes;
  private final PasswordHasherPort hasher;
  private final RefreshTokenPort refreshTokens;
  private final AccessTokenPort accessTokens;
  private final ClockPort clock;
  private final IdGeneratorPort ids;
  private final String unknownUserHash;

  public AuthService(
      UserRepositoryPort users,
      RefreshSessionRepositoryPort sessions,
      PasswordResetRepositoryPort resets,
      RecoveryCodePort recoveryCodes,
      PasswordHasherPort hasher,
      RefreshTokenPort refreshTokens,
      AccessTokenPort accessTokens,
      ClockPort clock,
      IdGeneratorPort ids) {
    this.users = users;
    this.sessions = sessions;
    this.resets = resets;
    this.recoveryCodes = recoveryCodes;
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
    var zone = TimeZones.parse(timeZone);
    var user = new User(ids.newId(), validEmail, hasher.hash(validPassword.value()), null, zone);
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
    // Sin cuenta o sin contraseña también se calcula un hash: el tiempo de respuesta no revela si
    // el correo existe.
    var hash = user.map(User::passwordHash).orElse(unknownUserHash);
    var matches = hasher.matches(validPassword.value(), hash);
    return matches ? user.map(u -> startSession(u.id())) : Optional.empty();
  }

  /** Vacío si {@code password} no es la de la cuenta que ya tiene ese correo (RF-01.9). */
  @Transactional
  public Optional<AuthTokens> enterWithGoogle(
      GoogleIdentity identity, String timeZone, String password) {
    var known = users.findByGoogleSubject(identity.subject());
    if (known.isPresent()) {
      return known.map(u -> startSession(u.id()));
    }
    var zone = TimeZones.parse(timeZone);
    var user = new User(ids.newId(), identity.email(), null, identity.subject(), zone);
    if (users.insertIfEmailFree(user)) {
      return Optional.of(startSession(user.id()));
    }
    // Otra entrada simultánea pudo crear la cuenta un instante antes.
    var created = users.findByGoogleSubject(identity.subject());
    if (created.isPresent()) {
      return created.map(u -> startSession(u.id()));
    }
    if (password == null) {
      throw new LinkRequiredException();
    }
    var owner =
        users
            .findByEmail(identity.email())
            .filter(u -> u.passwordHash() != null)
            .filter(u -> hasher.matches(password, u.passwordHash()));
    owner.ifPresent(u -> users.linkGoogle(u.id(), identity.subject()));
    return owner.map(u -> startSession(u.id()));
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

  /** Un código nuevo reemplaza al anterior (RF-24.2). */
  @Transactional
  public Recovery startRecovery(Email email) {
    var found = users.findByEmail(email);
    if (found.isEmpty()) {
      return new Recovery.NoAccount();
    }
    var user = found.get();
    if (user.passwordHash() == null) {
      return new Recovery.OnlyGoogle();
    }
    var code = recoveryCodes.generate();
    resets.save(PasswordReset.start(user.id(), hasher.hash(code), clock.now()));
    return new Recovery.WithCode(code);
  }

  /** Cambia la contraseña, cierra todas las sesiones y empieza una nueva (RF-24.3). */
  @Transactional
  public Optional<AuthTokens> resetPassword(String email, String code, String newPassword) {
    var validPassword = new RawPassword(newPassword);
    var validEmail = new Email(email);
    var now = clock.now();
    var reset =
        users
            .findByEmail(validEmail)
            .flatMap(u -> resets.lock(u.id()))
            .filter(r -> r.isUsable(now));
    // Sin código vigente también se calcula un hash, como al iniciar sesión.
    var hash = reset.map(PasswordReset::codeHash).orElse(unknownUserHash);
    var matches = hasher.matches(code == null ? "" : code, hash);
    if (reset.isEmpty()) {
      return Optional.empty();
    }
    var userId = reset.get().userId();
    if (!matches) {
      resets.save(reset.get().failed());
      return Optional.empty();
    }
    resets.delete(userId);
    users.updatePassword(userId, hasher.hash(validPassword.value()));
    sessions.revokeAll(userId, now);
    return Optional.of(startSession(userId));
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
}

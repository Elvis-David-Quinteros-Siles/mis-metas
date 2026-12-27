package com.mismetas.auth.application;

import com.mismetas.auth.application.port.out.AccessTokenPort;
import com.mismetas.auth.application.port.out.PasswordHasherPort;
import com.mismetas.auth.application.port.out.RefreshSessionRepositoryPort;
import com.mismetas.auth.application.port.out.RefreshTokenPort;
import com.mismetas.auth.application.port.out.UserRepositoryPort;
import com.mismetas.auth.application.service.AuthService;
import com.mismetas.auth.domain.Email;
import com.mismetas.auth.domain.RefreshSession;
import com.mismetas.auth.domain.User;
import java.time.Duration;
import java.time.Instant;
import java.time.ZoneId;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;

/** Dobles en memoria de los puertos de auth. */
class AuthFakes {

  Instant now = Instant.parse("2026-12-25T12:00:00Z");
  int hashChecks;
  private long nextId = 1;

  final Map<UUID, User> users = new LinkedHashMap<>();
  final Map<UUID, RefreshSession> sessions = new LinkedHashMap<>();

  AuthService service() {
    var userRepository =
        new UserRepositoryPort() {
          @Override
          public Optional<User> findByEmail(Email email) {
            return users.values().stream().filter(u -> u.email().equals(email)).findFirst();
          }

          @Override
          public Optional<User> findByGoogleSubject(String subject) {
            throw new UnsupportedOperationException();
          }

          @Override
          public void linkGoogle(UUID id, String subject) {
            throw new UnsupportedOperationException();
          }

          @Override
          public Optional<User> findById(UUID id) {
            return Optional.ofNullable(users.get(id));
          }

          @Override
          public void updatePassword(UUID id, String passwordHash) {
            throw new UnsupportedOperationException();
          }

          @Override
          public void updateTimeZone(UUID id, ZoneId timeZone) {
            throw new UnsupportedOperationException();
          }

          @Override
          public void delete(UUID id) {
            throw new UnsupportedOperationException();
          }

          @Override
          public boolean insertIfEmailFree(User user) {
            if (findByEmail(user.email()).isPresent()) {
              return false;
            }
            users.put(user.id(), user);
            return true;
          }
        };
    var sessionRepository =
        new RefreshSessionRepositoryPort() {
          @Override
          public Optional<RefreshSession> lockByTokenHash(String tokenHash) {
            return sessions.values().stream()
                .filter(s -> s.tokenHash().equals(tokenHash))
                .findFirst();
          }

          @Override
          public Optional<RefreshSession> lockById(UUID id) {
            return Optional.ofNullable(sessions.get(id));
          }

          @Override
          public void insert(RefreshSession session) {
            sessions.put(session.id(), session);
          }

          @Override
          public void update(RefreshSession session) {
            sessions.put(session.id(), session);
          }

          @Override
          public void deleteExpiredBefore(Instant limit) {
            throw new UnsupportedOperationException();
          }

          @Override
          public void revokeAll(UUID userId, Instant at) {
            throw new UnsupportedOperationException();
          }

          @Override
          public void revokeFamily(UUID familyId, Instant at) {
            sessions.replaceAll((id, s) -> s.familyId().equals(familyId) ? s.revoked(at) : s);
          }
        };
    var hasher =
        new PasswordHasherPort() {
          @Override
          public String hash(String password) {
            return "hash:" + password.hashCode();
          }

          @Override
          public boolean matches(String password, String hash) {
            hashChecks++;
            return hash(password).equals(hash);
          }
        };
    var refreshTokens =
        new RefreshTokenPort() {
          @Override
          public String generate() {
            return "token-" + nextId++;
          }

          @Override
          public String hash(String token) {
            return "hash-" + token;
          }
        };
    AccessTokenPort accessTokens =
        (userId, issuedAt) ->
            new AccessTokenPort.AccessToken("jwt-" + userId, issuedAt.plus(Duration.ofMinutes(15)));
    return new AuthService(
        userRepository,
        sessionRepository,
        null, // La recuperación se prueba con la base real (RecoveryApiTest).
        null,
        hasher,
        refreshTokens,
        accessTokens,
        () -> now,
        () -> new UUID(0, nextId++));
  }
}

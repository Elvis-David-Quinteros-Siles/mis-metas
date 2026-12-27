package com.mismetas.auth.adapter.out.persistence;

import com.mismetas.auth.application.port.out.PasswordResetRepositoryPort;
import com.mismetas.auth.domain.PasswordReset;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.Optional;
import java.util.UUID;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
class JdbcPasswordResetRepository implements PasswordResetRepositoryPort {

  private final JdbcClient jdbc;

  JdbcPasswordResetRepository(JdbcClient jdbc) {
    this.jdbc = jdbc;
  }

  @Override
  public Optional<PasswordReset> lock(UUID userId) {
    return jdbc.sql(
            """
            select code_hash, expires_at, failed_attempts from password_resets
            where user_id = :user for update
            """)
        .param("user", userId)
        .query((row, i) ->
            new PasswordReset(
                userId,
                row.getString("code_hash"),
                row.getTimestamp("expires_at").toInstant(),
                row.getInt("failed_attempts")))
        .optional();
  }

  @Override
  public void save(PasswordReset reset) {
    jdbc.sql(
            """
            insert into password_resets (user_id, code_hash, expires_at, failed_attempts)
            values (:user, :hash, :expires, :failed)
            on conflict (user_id) do update set code_hash = excluded.code_hash,
              expires_at = excluded.expires_at, failed_attempts = excluded.failed_attempts
            """)
        .param("user", reset.userId())
        .param("hash", reset.codeHash())
        .param("expires", Timestamp.from(reset.expiresAt()))
        .param("failed", reset.failedAttempts())
        .update();
  }

  @Override
  public void delete(UUID userId) {
    jdbc.sql("delete from password_resets where user_id = :user").param("user", userId).update();
  }

  @Override
  public void deleteExpiredBefore(Instant limit) {
    jdbc.sql("delete from password_resets where expires_at < :limit")
        .param("limit", Timestamp.from(limit))
        .update();
  }
}

package com.mismetas.ai.adapter.out.persistence;

import com.mismetas.ai.application.port.out.AiUsagePort;
import java.time.LocalDate;
import java.util.UUID;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** Cada cambio es una sola orden: la base evita que dos consultas usen el mismo lugar. */
@Repository
class JdbcAiUsage implements AiUsagePort {

  private final JdbcClient database;

  JdbcAiUsage(JdbcClient database) {
    this.database = database;
  }

  @Override
  public boolean take(UUID userId, LocalDate date, int limit) {
    return database
            .sql(
                """
                insert into ai_usage (user_id, usage_date, request_count)
                select :user, :date, 1 where :limit > 0
                on conflict (user_id, usage_date) do update
                set request_count = ai_usage.request_count + 1
                where ai_usage.request_count < :limit
                """)
            .param("user", userId)
            .param("date", date)
            .param("limit", limit)
            .update()
        == 1;
  }

  @Override
  public void giveBack(UUID userId, LocalDate date) {
    database
        .sql(
            """
            update ai_usage set request_count = request_count - 1
            where user_id = :user and usage_date = :date and request_count > 0
            """)
        .param("user", userId)
        .param("date", date)
        .update();
  }

  @Override
  public int used(UUID userId, LocalDate date) {
    return database
        .sql("select request_count from ai_usage where user_id = :user and usage_date = :date")
        .param("user", userId)
        .param("date", date)
        .query(Integer.class)
        .optional()
        .orElse(0);
  }
}

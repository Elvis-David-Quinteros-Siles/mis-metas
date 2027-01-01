package com.mismetas.sync.adapter.out.persistence;

import com.mismetas.sync.application.port.out.ChangedKindsPort;
import jakarta.persistence.EntityManager;
import java.util.EnumSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;
import org.springframework.stereotype.Repository;

/** Una sola consulta: cada tabla responde con su índice por persona y revisión. */
@Repository
class JpaChangedKinds implements ChangedKindsPort {

  private static final Map<Kind, String> TABLES =
      Map.ofEntries(
          Map.entry(Kind.GOAL, "goals"),
          Map.entry(Kind.CHECK_IN, "check_ins"),
          Map.entry(Kind.REST_DAY, "rest_days"),
          Map.entry(Kind.REWARD, "rewards"),
          Map.entry(Kind.CHALLENGE, "challenges"),
          Map.entry(Kind.AREA, "areas"),
          Map.entry(Kind.PROJECT, "projects"),
          Map.entry(Kind.PROJECT_STEP, "project_steps"),
          Map.entry(Kind.TASK, "tasks"),
          Map.entry(Kind.SPECIAL_DATE, "special_dates"),
          Map.entry(Kind.DAY_FOCUS, "day_focus"),
          Map.entry(Kind.DAY_NOTE, "day_notes"),
          Map.entry(Kind.MONTH_REVIEW, "month_reviews"),
          Map.entry(Kind.LETTER, "letters"),
          Map.entry(Kind.WIN, "wins"),
          Map.entry(Kind.GARDEN, "account_gardens"),
          Map.entry(Kind.REMINDERS, "reminder_settings"),
          Map.entry(Kind.PURGED_GOAL, "purged_goals"));

  private static final String QUERY =
      EnumSet.allOf(Kind.class).stream()
          .map(kind ->
              "select '%s' where exists (select 1 from %s where user_id = :user and revision > :revision)"
                  .formatted(kind, TABLES.get(kind)))
          .collect(Collectors.joining(" union all "));

  private final EntityManager entities;

  JpaChangedKinds(EntityManager entities) {
    this.entities = entities;
  }

  @Override
  public Set<Kind> changedSince(UUID userId, int revision) {
    List<?> found =
        entities
            .createNativeQuery(QUERY)
            .setParameter("user", userId)
            .setParameter("revision", revision)
            .getResultList();
    var kinds = EnumSet.noneOf(Kind.class);
    found.forEach(name -> kinds.add(Kind.valueOf((String) name)));
    return kinds;
  }
}

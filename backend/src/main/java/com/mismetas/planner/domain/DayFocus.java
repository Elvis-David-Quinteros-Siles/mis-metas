package com.mismetas.planner.domain;

import com.mismetas.goal.domain.InvalidGoalException;
import java.time.LocalDate;
import java.util.List;
import java.util.Set;
import java.util.UUID;

/** Las metas o tareas que van primero en una fecha, en orden (RF-31.7). */
public record DayFocus(UUID userId, LocalDate localDate, List<UUID> itemIds, int revision)
    implements Planned {

  private static final int MAX_ITEMS = 3;

  public DayFocus {
    PlannerDates.required("localDate", localDate);
    itemIds = List.copyOf(itemIds);
    if (itemIds.size() > MAX_ITEMS || Set.copyOf(itemIds).size() < itemIds.size()) {
      throw new InvalidGoalException("itemIds");
    }
  }

  @Override
  public DayFocus withRevision(int newRevision) {
    return new DayFocus(userId, localDate, itemIds, newRevision);
  }
}

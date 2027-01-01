package com.mismetas.sync.application.port.in;

import com.mismetas.goal.domain.Area;
import com.mismetas.goal.domain.CheckIn;
import com.mismetas.goal.domain.Goal;
import com.mismetas.goal.domain.RestDay;
import com.mismetas.progress.domain.Challenge;
import com.mismetas.progress.domain.Garden;
import com.mismetas.progress.domain.Reward;
import com.mismetas.reminder.domain.ReminderSettings;
import java.util.List;
import java.util.UUID;

/**
 * Una página de cambios. Cada lista va en orden de revisión; {@code garden} y {@code reminders} son
 * nulos si no cambiaron.
 */
public record ChangeSet(
    List<Goal> goals,
    List<CheckIn> checkIns,
    List<RestDay> restDays,
    List<Reward> rewards,
    List<Challenge> challenges,
    List<Area> areas,
    Garden garden,
    ReminderSettings reminders,
    List<UUID> purgedGoalIds,
    int nextRevision,
    boolean hasMore) {}

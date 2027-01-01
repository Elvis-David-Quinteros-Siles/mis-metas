package com.mismetas.sync.application.port.in;

import com.mismetas.goal.domain.Area;
import com.mismetas.goal.domain.CheckIn;
import com.mismetas.goal.domain.Goal;
import com.mismetas.goal.domain.RestDay;
import com.mismetas.journal.domain.DayNote;
import com.mismetas.journal.domain.Letter;
import com.mismetas.journal.domain.MonthReview;
import com.mismetas.journal.domain.Win;
import com.mismetas.planner.domain.DayFocus;
import com.mismetas.planner.domain.Project;
import com.mismetas.planner.domain.ProjectStep;
import com.mismetas.planner.domain.SpecialDate;
import com.mismetas.planner.domain.Task;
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
    List<Project> projects,
    List<ProjectStep> projectSteps,
    List<Task> tasks,
    List<SpecialDate> specialDates,
    List<DayFocus> dayFocus,
    List<DayNote> dayNotes,
    List<MonthReview> monthReviews,
    List<Letter> letters,
    List<Win> wins,
    Garden garden,
    ReminderSettings reminders,
    List<UUID> purgedGoalIds,
    int nextRevision,
    boolean hasMore) {}

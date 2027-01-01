package com.mismetas.sync.application.service;

import com.mismetas.goal.application.port.out.AreaRepositoryPort;
import com.mismetas.goal.application.port.out.CheckInRepositoryPort;
import com.mismetas.goal.application.port.out.GoalRepositoryPort;
import com.mismetas.goal.application.port.out.PurgedGoal;
import com.mismetas.goal.application.port.out.RestDayRepositoryPort;
import com.mismetas.goal.domain.Area;
import com.mismetas.goal.domain.CheckIn;
import com.mismetas.goal.domain.Goal;
import com.mismetas.goal.domain.RestDay;
import com.mismetas.journal.application.port.out.JournalRepositoryPort;
import com.mismetas.journal.domain.DayNote;
import com.mismetas.journal.domain.Letter;
import com.mismetas.journal.domain.MonthReview;
import com.mismetas.journal.domain.Win;
import com.mismetas.planner.application.port.out.PlannerRepositoryPort;
import com.mismetas.planner.domain.DayFocus;
import com.mismetas.planner.domain.Project;
import com.mismetas.planner.domain.ProjectStep;
import com.mismetas.planner.domain.SpecialDate;
import com.mismetas.planner.domain.Task;
import com.mismetas.progress.application.port.out.ChallengeRepositoryPort;
import com.mismetas.progress.application.port.out.GardenRepositoryPort;
import com.mismetas.progress.application.port.out.RewardRepositoryPort;
import com.mismetas.progress.domain.Challenge;
import com.mismetas.progress.domain.Garden;
import com.mismetas.progress.domain.Reward;
import com.mismetas.reminder.application.port.out.ReminderRepositoryPort;
import com.mismetas.reminder.domain.ReminderSettings;
import com.mismetas.shared.application.port.out.SyncLogPort;
import com.mismetas.sync.application.port.in.ChangeSet;
import com.mismetas.sync.application.port.in.ChangesUseCase;
import com.mismetas.sync.application.port.out.ChangedKindsPort;
import com.mismetas.sync.application.port.out.ChangedKindsPort.Kind;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Stream;
import org.springframework.transaction.annotation.Isolation;
import org.springframework.transaction.annotation.Transactional;

public class ChangesService implements ChangesUseCase {

  private static final int MAX_PAGE = 500;

  private final GoalRepositoryPort goals;
  private final CheckInRepositoryPort checkIns;
  private final RestDayRepositoryPort restDays;
  private final RewardRepositoryPort rewards;
  private final ChallengeRepositoryPort challenges;
  private final AreaRepositoryPort areas;
  private final PlannerRepositoryPort planner;
  private final JournalRepositoryPort journal;
  private final GardenRepositoryPort gardens;
  private final ReminderRepositoryPort reminders;
  private final ChangedKindsPort changedKinds;
  private final SyncLogPort log;

  public ChangesService(
      GoalRepositoryPort goals,
      CheckInRepositoryPort checkIns,
      RestDayRepositoryPort restDays,
      RewardRepositoryPort rewards,
      ChallengeRepositoryPort challenges,
      AreaRepositoryPort areas,
      PlannerRepositoryPort planner,
      JournalRepositoryPort journal,
      GardenRepositoryPort gardens,
      ReminderRepositoryPort reminders,
      ChangedKindsPort changedKinds,
      SyncLogPort log) {
    this.goals = goals;
    this.checkIns = checkIns;
    this.restDays = restDays;
    this.rewards = rewards;
    this.challenges = challenges;
    this.areas = areas;
    this.planner = planner;
    this.journal = journal;
    this.gardens = gardens;
    this.reminders = reminders;
    this.changedKinds = changedKinds;
    this.log = log;
  }

  /**
   * Todas las lecturas ven el mismo instante de la base. Si no, una escritura entre dos de ellas
   * podría quedar detrás de {@code nextRevision} y el teléfono no la recibiría nunca.
   */
  @Override
  @Transactional(readOnly = true, isolation = Isolation.REPEATABLE_READ)
  public ChangeSet changes(UUID userId, int sinceRevision, int first) {
    // Casi siempre no hay nada nuevo: se responde con una sola consulta (RNF-02).
    if (log.currentRevision(userId) <= sinceRevision) {
      return new ChangeSet(
          List.of(),
          List.of(),
          List.of(),
          List.of(),
          List.of(),
          List.of(),
          List.of(),
          List.of(),
          List.of(),
          List.of(),
          List.of(),
          List.of(),
          List.of(),
          List.of(),
          List.of(),
          null,
          null,
          List.of(),
          sinceRevision,
          false);
    }
    int size = Math.clamp(first, 1, MAX_PAGE);
    var kinds = changedKinds.changedSince(userId, sinceRevision);
    var changedGoals =
        kinds.contains(Kind.GOAL)
            ? goals.changedSince(userId, sinceRevision, size + 1)
            : List.<Goal>of();
    var changedCheckIns =
        kinds.contains(Kind.CHECK_IN)
            ? checkIns.changedSince(userId, sinceRevision, size + 1)
            : List.<CheckIn>of();
    var changedRestDays =
        kinds.contains(Kind.REST_DAY)
            ? restDays.changedSince(userId, sinceRevision, size + 1)
            : List.<RestDay>of();
    var changedRewards =
        kinds.contains(Kind.REWARD)
            ? rewards.changedSince(userId, sinceRevision, size + 1)
            : List.<Reward>of();
    var changedChallenges =
        kinds.contains(Kind.CHALLENGE)
            ? challenges.changedSince(userId, sinceRevision, size + 1)
            : List.<Challenge>of();
    var changedAreas =
        kinds.contains(Kind.AREA)
            ? areas.changedSince(userId, sinceRevision, size + 1)
            : List.<Area>of();
    var changedProjects =
        kinds.contains(Kind.PROJECT)
            ? planner.projectsSince(userId, sinceRevision, size + 1)
            : List.<Project>of();
    var changedProjectSteps =
        kinds.contains(Kind.PROJECT_STEP)
            ? planner.stepsSince(userId, sinceRevision, size + 1)
            : List.<ProjectStep>of();
    var changedTasks =
        kinds.contains(Kind.TASK)
            ? planner.tasksSince(userId, sinceRevision, size + 1)
            : List.<Task>of();
    var changedSpecialDates =
        kinds.contains(Kind.SPECIAL_DATE)
            ? planner.datesSince(userId, sinceRevision, size + 1)
            : List.<SpecialDate>of();
    var changedDayFocus =
        kinds.contains(Kind.DAY_FOCUS)
            ? planner.focusSince(userId, sinceRevision, size + 1)
            : List.<DayFocus>of();
    var changedDayNotes =
        kinds.contains(Kind.DAY_NOTE)
            ? journal.notesSince(userId, sinceRevision, size + 1)
            : List.<DayNote>of();
    var changedMonthReviews =
        kinds.contains(Kind.MONTH_REVIEW)
            ? journal.reviewsSince(userId, sinceRevision, size + 1)
            : List.<MonthReview>of();
    var changedLetters =
        kinds.contains(Kind.LETTER)
            ? journal.lettersSince(userId, sinceRevision, size + 1)
            : List.<Letter>of();
    var changedWins =
        kinds.contains(Kind.WIN)
            ? journal.winsSince(userId, sinceRevision, size + 1)
            : List.<Win>of();
    var purged =
        kinds.contains(Kind.PURGED_GOAL)
            ? goals.purgedSince(userId, sinceRevision, size + 1)
            : List.<PurgedGoal>of();
    var changedReminders =
        kinds.contains(Kind.REMINDERS)
            ? reminders.find(userId)
            : Optional.<ReminderSettings>empty();
    // Lleva la misma revisión que la última meta eliminada: no se cuenta aparte.
    var garden = kinds.contains(Kind.GARDEN) ? gardens.find(userId) : Optional.<Garden>empty();
    // Cada escritura tiene su propia revisión: la última de la página separa lo que falta.
    var revisions =
        Stream.of(
                changedGoals.stream().map(Goal::revision),
                changedCheckIns.stream().map(CheckIn::revision),
                changedRestDays.stream().map(RestDay::revision),
                changedRewards.stream().map(Reward::revision),
                changedChallenges.stream().map(Challenge::revision),
                changedAreas.stream().map(Area::revision),
                changedProjects.stream().map(Project::revision),
                changedProjectSteps.stream().map(ProjectStep::revision),
                changedTasks.stream().map(Task::revision),
                changedSpecialDates.stream().map(SpecialDate::revision),
                changedDayFocus.stream().map(DayFocus::revision),
                changedDayNotes.stream().map(DayNote::revision),
                changedMonthReviews.stream().map(MonthReview::revision),
                changedLetters.stream().map(Letter::revision),
                changedWins.stream().map(Win::revision),
                purged.stream().map(PurgedGoal::revision),
                changedReminders.stream().map(ReminderSettings::revision))
            .flatMap(Function.identity())
            .mapToInt(Integer::intValue)
            .sorted()
            .toArray();
    boolean hasMore = revisions.length > size;
    int last =
        revisions.length == 0 ? sinceRevision : revisions[Math.min(size, revisions.length) - 1];
    return new ChangeSet(
        changedGoals.stream().filter(g -> g.revision() <= last).toList(),
        changedCheckIns.stream().filter(c -> c.revision() <= last).toList(),
        changedRestDays.stream().filter(r -> r.revision() <= last).toList(),
        changedRewards.stream().filter(r -> r.revision() <= last).toList(),
        changedChallenges.stream().filter(c -> c.revision() <= last).toList(),
        changedAreas.stream().filter(a -> a.revision() <= last).toList(),
        changedProjects.stream().filter(p -> p.revision() <= last).toList(),
        changedProjectSteps.stream().filter(p -> p.revision() <= last).toList(),
        changedTasks.stream().filter(p -> p.revision() <= last).toList(),
        changedSpecialDates.stream().filter(p -> p.revision() <= last).toList(),
        changedDayFocus.stream().filter(p -> p.revision() <= last).toList(),
        changedDayNotes.stream().filter(n -> n.revision() <= last).toList(),
        changedMonthReviews.stream().filter(r -> r.revision() <= last).toList(),
        changedLetters.stream().filter(l -> l.revision() <= last).toList(),
        changedWins.stream().filter(w -> w.revision() <= last).toList(),
        garden.filter(g -> g.revision() <= last).orElse(null),
        changedReminders.filter(r -> r.revision() <= last).orElse(null),
        purged.stream().filter(p -> p.revision() <= last).map(PurgedGoal::goalId).toList(),
        last,
        hasMore);
  }
}

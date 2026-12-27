package com.mismetas.sync.application.service;

import com.mismetas.goal.application.port.out.CheckInRepositoryPort;
import com.mismetas.goal.application.port.out.GoalRepositoryPort;
import com.mismetas.goal.application.port.out.PurgedGoal;
import com.mismetas.goal.application.port.out.RestDayRepositoryPort;
import com.mismetas.goal.domain.CheckIn;
import com.mismetas.goal.domain.Goal;
import com.mismetas.goal.domain.RestDay;
import com.mismetas.progress.application.port.out.ChallengeRepositoryPort;
import com.mismetas.progress.application.port.out.GardenRepositoryPort;
import com.mismetas.progress.application.port.out.RewardRepositoryPort;
import com.mismetas.progress.domain.Challenge;
import com.mismetas.progress.domain.Reward;
import com.mismetas.reminder.application.port.out.ReminderRepositoryPort;
import com.mismetas.reminder.domain.ReminderSettings;
import com.mismetas.shared.application.port.out.SyncLogPort;
import com.mismetas.sync.application.port.in.ChangeSet;
import com.mismetas.sync.application.port.in.ChangesUseCase;
import java.util.List;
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
  private final GardenRepositoryPort gardens;
  private final ReminderRepositoryPort reminders;
  private final SyncLogPort log;

  public ChangesService(
      GoalRepositoryPort goals,
      CheckInRepositoryPort checkIns,
      RestDayRepositoryPort restDays,
      RewardRepositoryPort rewards,
      ChallengeRepositoryPort challenges,
      GardenRepositoryPort gardens,
      ReminderRepositoryPort reminders,
      SyncLogPort log) {
    this.goals = goals;
    this.checkIns = checkIns;
    this.restDays = restDays;
    this.rewards = rewards;
    this.challenges = challenges;
    this.gardens = gardens;
    this.reminders = reminders;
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
          null,
          null,
          List.of(),
          sinceRevision,
          false);
    }
    int size = Math.clamp(first, 1, MAX_PAGE);
    var changedGoals = goals.changedSince(userId, sinceRevision, size + 1);
    var changedCheckIns = checkIns.changedSince(userId, sinceRevision, size + 1);
    var changedRestDays = restDays.changedSince(userId, sinceRevision, size + 1);
    var changedRewards = rewards.changedSince(userId, sinceRevision, size + 1);
    var changedChallenges = challenges.changedSince(userId, sinceRevision, size + 1);
    var purged = goals.purgedSince(userId, sinceRevision, size + 1);
    var changedReminders = reminders.find(userId).filter(r -> r.revision() > sinceRevision);
    // Lleva la misma revisión que la última meta eliminada: no se cuenta aparte.
    var garden = gardens.find(userId).filter(g -> g.revision() > sinceRevision);
    // Cada escritura tiene su propia revisión: la última de la página separa lo que falta.
    var revisions =
        Stream.of(
                changedGoals.stream().map(Goal::revision),
                changedCheckIns.stream().map(CheckIn::revision),
                changedRestDays.stream().map(RestDay::revision),
                changedRewards.stream().map(Reward::revision),
                changedChallenges.stream().map(Challenge::revision),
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
        garden.filter(g -> g.revision() <= last).orElse(null),
        changedReminders.filter(r -> r.revision() <= last).orElse(null),
        purged.stream().filter(p -> p.revision() <= last).map(PurgedGoal::goalId).toList(),
        last,
        hasMore);
  }
}

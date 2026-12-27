package com.mismetas.sync.application.service;

import com.mismetas.goal.application.port.out.CheckInRepositoryPort;
import com.mismetas.goal.application.port.out.GoalRepositoryPort;
import com.mismetas.goal.application.port.out.PurgedGoal;
import com.mismetas.goal.application.port.out.RestDayRepositoryPort;
import com.mismetas.goal.domain.CheckIn;
import com.mismetas.goal.domain.Goal;
import com.mismetas.goal.domain.RestDay;
import com.mismetas.reminder.application.port.out.ReminderRepositoryPort;
import com.mismetas.reminder.domain.ReminderSettings;
import com.mismetas.sync.application.port.in.ChangeSet;
import com.mismetas.sync.application.port.in.ChangesUseCase;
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
  private final ReminderRepositoryPort reminders;

  public ChangesService(
      GoalRepositoryPort goals,
      CheckInRepositoryPort checkIns,
      RestDayRepositoryPort restDays,
      ReminderRepositoryPort reminders) {
    this.goals = goals;
    this.checkIns = checkIns;
    this.restDays = restDays;
    this.reminders = reminders;
  }

  /**
   * Todas las lecturas ven el mismo instante de la base. Si no, una escritura entre dos de ellas
   * podría quedar detrás de {@code nextRevision} y el teléfono no la recibiría nunca.
   */
  @Override
  @Transactional(readOnly = true, isolation = Isolation.REPEATABLE_READ)
  public ChangeSet changes(UUID userId, int sinceRevision, int first) {
    int size = Math.clamp(first, 1, MAX_PAGE);
    var changedGoals = goals.changedSince(userId, sinceRevision, size + 1);
    var changedCheckIns = checkIns.changedSince(userId, sinceRevision, size + 1);
    var changedRestDays = restDays.changedSince(userId, sinceRevision, size + 1);
    var purged = goals.purgedSince(userId, sinceRevision, size + 1);
    var changedReminders = reminders.find(userId).filter(r -> r.revision() > sinceRevision);
    // Cada escritura tiene su propia revisión: la última de la página separa lo que falta.
    var revisions =
        Stream.of(
                changedGoals.stream().map(Goal::revision),
                changedCheckIns.stream().map(CheckIn::revision),
                changedRestDays.stream().map(RestDay::revision),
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
        changedReminders.filter(r -> r.revision() <= last).orElse(null),
        purged.stream().filter(p -> p.revision() <= last).map(PurgedGoal::goalId).toList(),
        last,
        hasMore);
  }
}

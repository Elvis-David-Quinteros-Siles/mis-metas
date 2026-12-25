package com.mismetas.goal.application.service;

import com.mismetas.goal.application.port.in.CreateGoalCommand;
import com.mismetas.goal.application.port.in.GoalResult;
import com.mismetas.goal.application.port.in.GoalUseCase;
import com.mismetas.goal.application.port.in.RecordCheckInCommand;
import com.mismetas.goal.application.port.in.UpdateGoalCommand;
import com.mismetas.goal.application.port.out.CheckInRepositoryPort;
import com.mismetas.goal.application.port.out.GoalRepositoryPort;
import com.mismetas.goal.domain.CheckIn;
import com.mismetas.goal.domain.Goal;
import com.mismetas.goal.domain.GoalDetails;
import com.mismetas.goal.domain.InvalidGoalException;
import com.mismetas.shared.application.port.out.ClockPort;
import com.mismetas.shared.application.port.out.RevisionPort;
import com.mismetas.shared.application.port.out.UserTimeZonePort;
import java.time.LocalDate;
import java.time.ZoneOffset;
import java.util.Optional;
import java.util.UUID;
import java.util.function.UnaryOperator;
import org.springframework.transaction.annotation.Transactional;

public class GoalService implements GoalUseCase {

  private static final ZoneOffset EARLIEST_MIDNIGHT = ZoneOffset.ofHours(14);

  private final GoalRepositoryPort goals;
  private final CheckInRepositoryPort checkIns;
  private final RevisionPort revisions;
  private final UserTimeZonePort timeZones;
  private final ClockPort clock;

  public GoalService(
      GoalRepositoryPort goals,
      CheckInRepositoryPort checkIns,
      RevisionPort revisions,
      UserTimeZonePort timeZones,
      ClockPort clock) {
    this.goals = goals;
    this.checkIns = checkIns;
    this.revisions = revisions;
    this.timeZones = timeZones;
    this.clock = clock;
  }

  @Override
  @Transactional
  public GoalResult create(UUID userId, CreateGoalCommand command) {
    revisions.lock(userId);
    var existing = goals.find(userId, command.id());
    if (existing.isPresent()) {
      return new GoalResult.Conflict(existing.get());
    }
    if (goals.idExists(command.id())) {
      throw new InvalidGoalException("id");
    }
    requireExistingPhoto(null, command.details().photoId());
    return save(
        Goal.create(
            command.id(),
            userId,
            command.details(),
            command.days(),
            command.effectiveFrom(),
            latestDate()));
  }

  @Override
  @Transactional
  public GoalResult update(UUID userId, UpdateGoalCommand command) {
    revisions.lock(userId);
    var found = findAvailable(userId, command.id());
    if (found.isEmpty()) {
      return new GoalResult.NotFound();
    }
    var goal = found.get();
    if (goal.revision() != command.baseRevision()) {
      return new GoalResult.Conflict(goal);
    }
    var old = goal.details();
    var details =
        new GoalDetails(
            command.text().or(old.text()),
            command.dayPart().or(old.dayPart()),
            command.cue().or(old.cue()),
            command.why().or(old.why()),
            command.minimalVersion().or(old.minimalVersion()),
            command.photoId().or(old.photoId()));
    requireExistingPhoto(old.photoId(), details.photoId());
    var updated = goal.withDetails(details);
    if (command.days().present()) {
      updated = updated.reschedule(command.days().value(), command.effectiveFrom(), latestDate());
    }
    return save(updated);
  }

  @Override
  @Transactional
  public GoalResult delete(UUID userId, UUID goalId) {
    return change(userId, goalId, goal -> goal.deleted(clock.now()));
  }

  @Override
  @Transactional
  public GoalResult restore(UUID userId, UUID goalId) {
    return change(userId, goalId, this::restored);
  }

  @Override
  @Transactional
  public Optional<CheckIn> recordCheckIn(UUID userId, RecordCheckInCommand command) {
    revisions.lock(userId);
    return findAvailable(userId, command.goalId())
        .map(goal -> {
          var checkIn = checkInFor(goal, command).withRevision(revisions.next(userId));
          checkIns.save(checkIn);
          return checkIn;
        });
  }

  private CheckIn checkInFor(Goal goal, RecordCheckInCommand command) {
    var checkIn =
        CheckIn.record(command.id(), goal, command.localDate(), command.status(), latestDate());
    var existing = checkIns.find(goal.userId(), goal.id(), command.localDate());
    if (existing.isPresent()) {
      return existing.get().withStatus(command.status());
    }
    if (checkIns.idExists(command.id())) {
      throw new InvalidGoalException("id");
    }
    return checkIn;
  }

  private GoalResult change(UUID userId, UUID goalId, UnaryOperator<Goal> action) {
    revisions.lock(userId);
    return findAvailable(userId, goalId)
        .map(goal -> save(action.apply(goal)))
        .orElseGet(GoalResult.NotFound::new);
  }

  private Goal restored(Goal goal) {
    if (goal.deletedAt() == null) {
      return goal;
    }
    var zone = timeZones.timeZone(goal.userId());
    var deletedOn = goal.deletedAt().atZone(zone).toLocalDate();
    var fulfilled =
        checkIns
            .find(goal.userId(), goal.id(), deletedOn)
            .filter(c -> c.status().isFulfilled())
            .isPresent();
    return goal.restored(deletedOn, fulfilled, clock.now().atZone(zone).toLocalDate());
  }

  private GoalResult save(Goal goal) {
    var saved = goal.withRevision(revisions.next(goal.userId()));
    goals.save(saved);
    return new GoalResult.Saved(saved);
  }

  private Optional<Goal> findAvailable(UUID userId, UUID goalId) {
    return goals.find(userId, goalId).filter(goal -> !goal.isExpired(clock.now()));
  }

  /** Las fotos llegan en la Fase 6: hasta entonces no existe ninguna. */
  private static void requireExistingPhoto(UUID current, UUID wanted) {
    if (wanted != null && !wanted.equals(current)) {
      throw new InvalidGoalException("photoId");
    }
  }

  private LocalDate latestDate() {
    return clock.now().atOffset(EARLIEST_MIDNIGHT).toLocalDate();
  }
}

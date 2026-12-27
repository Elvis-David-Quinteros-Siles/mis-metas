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
import com.mismetas.shared.application.port.out.PhotoExistsPort;
import com.mismetas.shared.application.port.out.SyncLogPort;
import com.mismetas.shared.application.port.out.SyncLogPort.AppliedOperation;
import com.mismetas.shared.application.port.out.SyncLogPort.EntityType;
import com.mismetas.shared.application.port.out.UserTimeZonePort;
import java.util.Optional;
import java.util.UUID;
import java.util.function.UnaryOperator;
import org.springframework.transaction.annotation.Transactional;

public class GoalService implements GoalUseCase {

  private final GoalRepositoryPort goals;
  private final CheckInRepositoryPort checkIns;
  private final SyncLogPort log;
  private final UserTimeZonePort timeZones;
  private final PhotoExistsPort photos;
  private final ClockPort clock;

  public GoalService(
      GoalRepositoryPort goals,
      CheckInRepositoryPort checkIns,
      SyncLogPort log,
      UserTimeZonePort timeZones,
      PhotoExistsPort photos,
      ClockPort clock) {
    this.goals = goals;
    this.checkIns = checkIns;
    this.log = log;
    this.timeZones = timeZones;
    this.photos = photos;
    this.clock = clock;
  }

  @Override
  @Transactional
  public GoalResult create(UUID userId, UUID operationId, CreateGoalCommand command) {
    log.lock(userId);
    var repeated = repeatedGoal(userId, operationId, command.id());
    if (repeated.isPresent()) {
      return repeated.get();
    }
    var existing = goals.find(userId, command.id());
    if (existing.isPresent()) {
      return new GoalResult.Conflict(existing.get());
    }
    if (goals.idExists(command.id())) {
      throw new InvalidGoalException("id");
    }
    requireExistingPhoto(userId, null, command.details().photoId());
    return save(
        operationId,
        Goal.create(
            command.id(),
            userId,
            command.details(),
            command.days(),
            command.effectiveFrom(),
            WorldDate.latest(clock)));
  }

  @Override
  @Transactional
  public GoalResult update(UUID userId, UUID operationId, UpdateGoalCommand command) {
    log.lock(userId);
    var repeated = repeatedGoal(userId, operationId, command.id());
    if (repeated.isPresent()) {
      return repeated.get();
    }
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
    requireExistingPhoto(userId, old.photoId(), details.photoId());
    var updated = goal.withDetails(details);
    if (command.days().present()) {
      updated =
          updated.reschedule(
              command.days().value(), command.effectiveFrom(), WorldDate.latest(clock));
    }
    if (command.restartedOn().present()) {
      updated = updated.restarted(command.restartedOn().value(), WorldDate.latest(clock));
    }
    return save(operationId, updated);
  }

  @Override
  @Transactional
  public GoalResult delete(UUID userId, UUID operationId, UUID goalId) {
    return change(userId, operationId, goalId, goal -> goal.deleted(clock.now()));
  }

  @Override
  @Transactional
  public GoalResult restore(UUID userId, UUID operationId, UUID goalId) {
    return change(userId, operationId, goalId, this::restored);
  }

  @Override
  @Transactional
  public Optional<CheckIn> recordCheckIn(
      UUID userId, UUID operationId, RecordCheckInCommand command) {
    log.lock(userId);
    var goal = findAvailable(userId, command.goalId());
    if (goal.isEmpty()) {
      return Optional.empty();
    }
    var applied = log.findApplied(userId, operationId);
    if (applied.isPresent()) {
      var current = checkIns.find(userId, command.goalId(), command.localDate());
      requireSame(applied.get(), EntityType.CHECK_IN, current.map(CheckIn::id).orElse(null));
      return current;
    }
    var checkIn = checkInFor(goal.get(), command);
    var operation = new AppliedOperation(EntityType.CHECK_IN, checkIn.id());
    var saved = checkIn.withRevision(log.apply(userId, operationId, operation, clock.now()));
    checkIns.save(saved);
    return Optional.of(saved);
  }

  private CheckIn checkInFor(Goal goal, RecordCheckInCommand command) {
    var checkIn =
        CheckIn.record(
            command.id(),
            goal,
            command.localDate(),
            command.status(),
            command.skipped(),
            WorldDate.latest(clock));
    var existing = checkIns.find(goal.userId(), goal.id(), command.localDate());
    if (existing.isPresent()) {
      return existing.get().withStatus(command.status(), command.skipped());
    }
    if (checkIns.idExists(command.id())) {
      throw new InvalidGoalException("id");
    }
    return checkIn;
  }

  private GoalResult change(
      UUID userId, UUID operationId, UUID goalId, UnaryOperator<Goal> action) {
    log.lock(userId);
    return repeatedGoal(userId, operationId, goalId)
        .or(() -> findAvailable(userId, goalId).map(goal -> save(operationId, action.apply(goal))))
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

  /** Si la operación ya se aplicó, el estado actual de la meta (P-07). */
  private Optional<GoalResult> repeatedGoal(UUID userId, UUID operationId, UUID goalId) {
    return log.findApplied(userId, operationId)
        .map(applied -> {
          requireSame(applied, EntityType.GOAL, goalId);
          return findAvailable(userId, goalId)
              .<GoalResult>map(GoalResult.Saved::new)
              .orElseGet(GoalResult.NotFound::new);
        });
  }

  /** Un {@code operationId} no puede servir para dos cambios distintos. */
  private static void requireSame(AppliedOperation applied, EntityType type, UUID entityId) {
    if (applied.type() != type || !applied.entityId().equals(entityId)) {
      throw new InvalidGoalException("operationId");
    }
  }

  private GoalResult save(UUID operationId, Goal goal) {
    var operation = new AppliedOperation(EntityType.GOAL, goal.id());
    var saved = goal.withRevision(log.apply(goal.userId(), operationId, operation, clock.now()));
    goals.save(saved);
    return new GoalResult.Saved(saved);
  }

  private Optional<Goal> findAvailable(UUID userId, UUID goalId) {
    return goals.find(userId, goalId).filter(goal -> !goal.isExpired(clock.now()));
  }

  private void requireExistingPhoto(UUID userId, UUID current, UUID wanted) {
    if (wanted != null && !wanted.equals(current) && !photos.photoExists(userId, wanted)) {
      throw new InvalidGoalException("photoId");
    }
  }
}

package com.mismetas.goal.application.service;

import com.mismetas.goal.application.port.in.AddAmountCommand;
import com.mismetas.goal.application.port.in.CreateGoalCommand;
import com.mismetas.goal.application.port.in.GoalResult;
import com.mismetas.goal.application.port.in.GoalUseCase;
import com.mismetas.goal.application.port.in.RecordCheckInCommand;
import com.mismetas.goal.application.port.in.UpdateGoalCommand;
import com.mismetas.goal.application.port.out.AreaRepositoryPort;
import com.mismetas.goal.application.port.out.CheckInRepositoryPort;
import com.mismetas.goal.application.port.out.GoalRepositoryPort;
import com.mismetas.goal.domain.Area;
import com.mismetas.goal.domain.CheckIn;
import com.mismetas.goal.domain.Goal;
import com.mismetas.goal.domain.GoalDetails;
import com.mismetas.goal.domain.InvalidGoalException;
import com.mismetas.goal.domain.Measure;
import com.mismetas.goal.domain.Ramp;
import com.mismetas.shared.application.port.out.ClockPort;
import com.mismetas.shared.application.port.out.PhotoExistsPort;
import com.mismetas.shared.application.port.out.SyncLogPort;
import com.mismetas.shared.application.port.out.SyncLogPort.AppliedOperation;
import com.mismetas.shared.application.port.out.SyncLogPort.EntityType;
import com.mismetas.shared.application.port.out.UserTimeZonePort;
import java.time.LocalDate;
import java.util.Optional;
import java.util.UUID;
import java.util.function.BiFunction;
import java.util.function.UnaryOperator;
import org.springframework.transaction.annotation.Transactional;

public class GoalService implements GoalUseCase {

  private final GoalRepositoryPort goals;
  private final CheckInRepositoryPort checkIns;
  private final AreaRepositoryPort areas;
  private final SyncLogPort log;
  private final UserTimeZonePort timeZones;
  private final PhotoExistsPort photos;
  private final ClockPort clock;

  public GoalService(
      GoalRepositoryPort goals,
      CheckInRepositoryPort checkIns,
      AreaRepositoryPort areas,
      SyncLogPort log,
      UserTimeZonePort timeZones,
      PhotoExistsPort photos,
      ClockPort clock) {
    this.goals = goals;
    this.checkIns = checkIns;
    this.areas = areas;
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
    requireExistingArea(userId, null, command.details().areaId());
    requireNearRamp(command.details().ramp());
    return save(
        operationId,
        Goal.create(
            command.id(),
            userId,
            command.details(),
            command.rhythm(),
            command.effectiveFrom(),
            clock.latestDate()));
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
    var measure =
        new Measure(
            command.target().or(old.measure().target()),
            command.unit().or(old.measure().unit()),
            command.durationMinutes().or(old.measure().durationMinutes()));
    var details =
        new GoalDetails(
            command.text().or(old.text()),
            command.dayPart().or(old.dayPart()),
            command.cue().or(old.cue()),
            command.why().or(old.why()),
            command.minimalVersion().or(old.minimalVersion()),
            command.photoId().or(old.photoId()),
            measure,
            required("important", command.important().or(old.important())),
            command.areaId().or(old.areaId()),
            required("quitting", command.quitting().or(old.quitting())),
            ramp(command, old, measure));
    requireNearRamp(details.ramp());
    requireExistingPhoto(userId, old.photoId(), details.photoId());
    requireExistingArea(userId, old.areaId(), details.areaId());
    var updated = goal.withDetails(details);
    if (command.rhythm().present()) {
      if (command.pause() != null) {
        throw new InvalidGoalException("pause");
      }
      updated =
          updated.reschedule(
              command.rhythm().value(), command.effectiveFrom(), today(userId), clock.latestDate());
    }
    if (command.pause() != null) {
      var pause = command.pause();
      updated = updated.paused(pause.from(), pause.until(), clock.latestDate());
    }
    if (command.restartedOn().present()) {
      updated = updated.restarted(command.restartedOn().value(), clock.latestDate());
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
    return changeDay(
        userId,
        operationId,
        command.goalId(),
        command.id(),
        command.localDate(),
        (day, target) -> day.marked(command.status(), command.skipped(), target));
  }

  @Override
  @Transactional
  public Optional<CheckIn> addAmount(UUID userId, UUID operationId, AddAmountCommand command) {
    return changeDay(
        userId,
        operationId,
        command.goalId(),
        command.id(),
        command.localDate(),
        (day, target) -> day.adding(command.delta(), target));
  }

  /** {@code change} recibe el registro de ese día y su cantidad. */
  private Optional<CheckIn> changeDay(
      UUID userId,
      UUID operationId,
      UUID goalId,
      UUID id,
      LocalDate date,
      BiFunction<CheckIn, Integer, CheckIn> change) {
    log.lock(userId);
    var goal = findAvailable(userId, goalId);
    if (goal.isEmpty()) {
      return Optional.empty();
    }
    var applied = log.findApplied(userId, operationId);
    if (applied.isPresent()) {
      var current = checkIns.find(userId, goalId, date);
      requireSame(applied.get(), EntityType.CHECK_IN, current.map(CheckIn::id).orElse(null));
      return current;
    }
    var day = dayFor(goal.get(), id, date);
    var changed = change.apply(day, dayTarget(goal.get(), day));
    var operation = new AppliedOperation(EntityType.CHECK_IN, changed.id());
    var saved = changed.withRevision(log.apply(userId, operationId, operation, clock.now()));
    checkIns.save(saved);
    return Optional.of(saved);
  }

  /** El registro de ese día, que conserva su id (S-13), o uno vacío. */
  private CheckIn dayFor(Goal goal, UUID id, LocalDate date) {
    var empty = CheckIn.empty(id, goal, date, clock.latestDate());
    var existing = checkIns.find(goal.userId(), goal.id(), date);
    if (existing.isEmpty() && checkIns.idExists(id)) {
      throw new InvalidGoalException("id");
    }
    return existing.orElse(empty);
  }

  /** Un día anterior conserva la cantidad que tenía (RF-20.6). */
  private Integer dayTarget(Goal goal, CheckIn day) {
    var isPast = day.localDate().isBefore(today(goal.userId()));
    return isPast && day.target() != null ? day.target() : goal.details().measure().target();
  }

  private LocalDate today(UUID userId) {
    return clock.now().atZone(timeZones.timeZone(userId)).toLocalDate();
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

  /**
   * La app 13 puede cambiar la cantidad sin saber de la subida: si ya no tiene sentido, se quita
   * (RNF-14).
   */
  private static Ramp ramp(UpdateGoalCommand command, GoalDetails old, Measure measure) {
    if (command.ramp().present()) {
      return command.ramp().value();
    }
    var ramp = old.ramp();
    return ramp != null && measure.isSameKind(old.measure()) && ramp.fits(measure) ? ramp : null;
  }

  /** Los 7 días pueden contarse desde mañana, si hoy ya se cumplió con el valor anterior. */
  private void requireNearRamp(Ramp ramp) {
    if (ramp != null && ramp.since().isAfter(clock.latestDate().plusDays(1))) {
      throw new InvalidGoalException("ramp");
    }
  }

  private static boolean required(String field, Boolean value) {
    if (value == null) {
      throw new InvalidGoalException(field);
    }
    return value;
  }

  /** También vale un área quitada: otro teléfono pudo quitarla sin que este lo supiera. */
  private void requireExistingArea(UUID userId, UUID current, UUID wanted) {
    if (wanted != null
        && !wanted.equals(current)
        && !Area.BUILT_IN.contains(wanted)
        && areas.find(userId, wanted).isEmpty()) {
      throw new InvalidGoalException("areaId");
    }
  }

  private void requireExistingPhoto(UUID userId, UUID current, UUID wanted) {
    if (wanted != null && !wanted.equals(current) && !photos.photoExists(userId, wanted)) {
      throw new InvalidGoalException("photoId");
    }
  }
}

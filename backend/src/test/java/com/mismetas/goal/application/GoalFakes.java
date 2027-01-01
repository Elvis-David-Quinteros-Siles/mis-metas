package com.mismetas.goal.application;

import com.mismetas.goal.application.port.in.PurgeGoalsUseCase.ExpiredGoal;
import com.mismetas.goal.application.port.out.AreaRepositoryPort;
import com.mismetas.goal.application.port.out.CheckInRepositoryPort;
import com.mismetas.goal.application.port.out.GoalRepositoryPort;
import com.mismetas.goal.application.port.out.PurgedGoal;
import com.mismetas.goal.application.service.GoalService;
import com.mismetas.goal.domain.Area;
import com.mismetas.goal.domain.CheckIn;
import com.mismetas.goal.domain.Goal;
import com.mismetas.shared.application.port.out.SyncLogPort;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;

/** Dobles en memoria de los puertos de metas. */
class GoalFakes {

  Instant now = Instant.parse("2026-12-25T12:00:00Z");
  int revision;
  final Map<UUID, Goal> goals = new LinkedHashMap<>();
  final Map<UUID, CheckIn> checkIns = new LinkedHashMap<>();

  GoalService service() {
    var goalRepository =
        new GoalRepositoryPort() {
          @Override
          public Optional<Goal> find(UUID userId, UUID id) {
            return Optional.ofNullable(goals.get(id)).filter(g -> g.userId().equals(userId));
          }

          @Override
          public boolean idExists(UUID id) {
            return goals.containsKey(id);
          }

          @Override
          public List<Goal> changedSince(UUID userId, int revision, int limit) {
            throw new UnsupportedOperationException();
          }

          @Override
          public void save(Goal goal) {
            goals.put(goal.id(), goal);
          }

          @Override
          public List<ExpiredGoal> deletedUntil(Instant limit) {
            throw new UnsupportedOperationException();
          }

          @Override
          public void purge(Goal goal, int revision) {
            throw new UnsupportedOperationException();
          }

          @Override
          public List<PurgedGoal> purgedSince(UUID userId, int revision, int limit) {
            throw new UnsupportedOperationException();
          }
        };
    var checkInRepository =
        new CheckInRepositoryPort() {
          @Override
          public Optional<CheckIn> find(UUID userId, UUID goalId, LocalDate date) {
            return checkIns.values().stream()
                .filter(c -> c.userId().equals(userId) && c.goalId().equals(goalId))
                .filter(c -> c.localDate().equals(date))
                .findFirst();
          }

          @Override
          public boolean idExists(UUID id) {
            return checkIns.containsKey(id);
          }

          @Override
          public List<CheckIn> changedSince(UUID userId, int revision, int limit) {
            throw new UnsupportedOperationException();
          }

          @Override
          public int countFulfilled(UUID goalId) {
            throw new UnsupportedOperationException();
          }

          @Override
          public void save(CheckIn checkIn) {
            checkIns.put(checkIn.id(), checkIn);
          }
        };
    var log =
        new SyncLogPort() {

          @Override
          public int currentRevision(UUID userId) {
            return 0;
          }

          @Override
          public void lock(UUID userId) {}

          @Override
          public Optional<AppliedOperation> findApplied(UUID userId, UUID operationId) {
            return Optional.empty();
          }

          @Override
          public int apply(UUID userId, UUID operationId, AppliedOperation op, Instant at) {
            return nextRevision(userId);
          }

          @Override
          public int nextRevision(UUID userId) {
            return ++revision;
          }

          @Override
          public void deleteAppliedBefore(Instant limit) {
            throw new UnsupportedOperationException();
          }
        };
    var areaRepository =
        new AreaRepositoryPort() {
          @Override
          public Optional<Area> find(UUID userId, UUID id) {
            return Optional.empty();
          }

          @Override
          public List<Area> changedSince(UUID userId, int revision, int limit) {
            throw new UnsupportedOperationException();
          }

          @Override
          public void save(Area area) {
            throw new UnsupportedOperationException();
          }
        };
    return new GoalService(
        goalRepository,
        checkInRepository,
        areaRepository,
        log,
        userId -> ZoneId.of("America/La_Paz"),
        (userId, photoId) -> false,
        () -> now);
  }
}

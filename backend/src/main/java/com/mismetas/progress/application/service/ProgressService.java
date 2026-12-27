package com.mismetas.progress.application.service;

import com.mismetas.goal.application.port.out.GoalRepositoryPort;
import com.mismetas.goal.domain.Goal;
import com.mismetas.goal.domain.InvalidGoalException;
import com.mismetas.progress.application.port.in.ProgressUseCase;
import com.mismetas.progress.application.port.out.ChallengeRepositoryPort;
import com.mismetas.progress.application.port.out.RewardRepositoryPort;
import com.mismetas.progress.domain.Challenge;
import com.mismetas.progress.domain.Reward;
import com.mismetas.shared.application.port.out.ClockPort;
import com.mismetas.shared.application.port.out.SyncLogPort;
import com.mismetas.shared.application.port.out.SyncLogPort.AppliedOperation;
import com.mismetas.shared.application.port.out.SyncLogPort.EntityType;
import java.util.Optional;
import java.util.UUID;
import org.springframework.transaction.annotation.Transactional;

public class ProgressService implements ProgressUseCase {

  private final GoalRepositoryPort goals;
  private final ChallengeRepositoryPort challenges;
  private final RewardRepositoryPort rewards;
  private final SyncLogPort log;
  private final ClockPort clock;

  public ProgressService(
      GoalRepositoryPort goals,
      ChallengeRepositoryPort challenges,
      RewardRepositoryPort rewards,
      SyncLogPort log,
      ClockPort clock) {
    this.goals = goals;
    this.challenges = challenges;
    this.rewards = rewards;
    this.log = log;
    this.clock = clock;
  }

  @Override
  @Transactional
  public Optional<Challenge> startChallenge(
      UUID userId, UUID operationId, StartChallengeCommand command) {
    log.lock(userId);
    var goal = findAvailable(userId, command.goalId());
    if (goal.isEmpty()) {
      return Optional.empty();
    }
    var applied = appliedId(userId, operationId, EntityType.CHALLENGE);
    if (applied.isPresent()) {
      var current = challenges.find(userId, applied.get());
      requireSame(current.map(Challenge::goalId), command.goalId());
      return current;
    }
    var wanted =
        Challenge.start(
            command.id(), goal.get(), command.days(), command.startedOn(), clock.latestDate());
    var active = challenges.findActive(userId, command.goalId());
    if (active.isEmpty() && challenges.idExists(command.id())) {
      throw new InvalidGoalException("id");
    }
    return Optional.of(save(operationId, active.orElse(wanted)));
  }

  @Override
  @Transactional
  public Optional<Challenge> endChallenge(
      UUID userId, UUID operationId, EndChallengeCommand command) {
    log.lock(userId);
    var found =
        challenges
            .find(userId, command.id())
            .filter(challenge -> findAvailable(userId, challenge.goalId()).isPresent());
    var applied = appliedId(userId, operationId, EntityType.CHALLENGE);
    if (found.isEmpty()) {
      return found;
    }
    if (applied.isPresent()) {
      requireSame(applied, command.id());
      return found;
    }
    if (!found.get().isActive()) {
      return found;
    }
    var ended = found.get().ended(command.end(), command.endedOn(), clock.latestDate());
    return Optional.of(save(operationId, ended));
  }

  @Override
  @Transactional
  public Optional<Reward> saveReward(UUID userId, UUID operationId, SaveRewardCommand command) {
    log.lock(userId);
    if (findAvailable(userId, command.goalId()).isEmpty()) {
      return Optional.empty();
    }
    var applied = appliedId(userId, operationId, EntityType.REWARD);
    if (applied.isPresent()) {
      var current = rewards.find(userId, applied.get());
      requireSame(current.map(Reward::goalId), command.goalId());
      return current;
    }
    var wanted =
        new Reward(
            command.id(),
            command.goalId(),
            userId,
            command.milestone(),
            command.challengeId(),
            command.text(),
            command.enjoyedOn(),
            command.removed(),
            0);
    if (wanted.challengeId() != null && !isOfGoal(wanted)) {
      return Optional.empty();
    }
    var existing = rewards.findSame(wanted);
    if (existing.isEmpty() && rewards.idExists(wanted.id())) {
      throw new InvalidGoalException("id");
    }
    var reward = wanted.withId(existing.map(Reward::id).orElse(wanted.id()));
    var operation = new AppliedOperation(EntityType.REWARD, reward.id());
    var saved = reward.withRevision(log.apply(userId, operationId, operation, clock.now()));
    rewards.save(saved);
    return Optional.of(saved);
  }

  private boolean isOfGoal(Reward reward) {
    return challenges
        .find(reward.userId(), reward.challengeId())
        .filter(challenge -> challenge.goalId().equals(reward.goalId()))
        .isPresent();
  }

  private Challenge save(UUID operationId, Challenge challenge) {
    var operation = new AppliedOperation(EntityType.CHALLENGE, challenge.id());
    var saved =
        challenge.withRevision(log.apply(challenge.userId(), operationId, operation, clock.now()));
    challenges.save(saved);
    return saved;
  }

  private Optional<Goal> findAvailable(UUID userId, UUID goalId) {
    return goals.find(userId, goalId).filter(goal -> !goal.isExpired(clock.now()));
  }

  /** Lo que cambió esa operación, si ya se aplicó (P-07). */
  private Optional<UUID> appliedId(UUID userId, UUID operationId, EntityType type) {
    return log.findApplied(userId, operationId)
        .map(applied -> {
          if (applied.type() != type) {
            throw new InvalidGoalException("operationId");
          }
          return applied.entityId();
        });
  }

  /** Un {@code operationId} no puede servir para dos cambios distintos. */
  private static void requireSame(Optional<UUID> applied, UUID wanted) {
    if (applied.filter(wanted::equals).isEmpty()) {
      throw new InvalidGoalException("operationId");
    }
  }
}

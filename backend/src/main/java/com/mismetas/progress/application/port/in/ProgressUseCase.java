package com.mismetas.progress.application.port.in;

import com.mismetas.progress.domain.Challenge;
import com.mismetas.progress.domain.ChallengeEnd;
import com.mismetas.progress.domain.Reward;
import java.time.LocalDate;
import java.util.Optional;
import java.util.UUID;

/**
 * Premios y retos. Vacío si la meta o el reto no existen. Repetir un {@code operationId} no repite
 * el cambio: devuelve el estado actual. Los datos no válidos lanzan {@link
 * com.mismetas.goal.domain.InvalidGoalException}.
 */
public interface ProgressUseCase {

  record StartChallengeCommand(UUID id, UUID goalId, int days, LocalDate startedOn) {}

  record EndChallengeCommand(UUID id, ChallengeEnd end, LocalDate endedOn) {}

  record SaveRewardCommand(
      UUID id,
      UUID goalId,
      Integer milestone,
      UUID challengeId,
      String text,
      LocalDate enjoyedOn,
      boolean removed) {

    @Override
    public String toString() {
      return "SaveRewardCommand[oculto]";
    }
  }

  /** Si la meta ya tiene un reto activo, devuelve ese (S-77). */
  Optional<Challenge> startChallenge(UUID userId, UUID operationId, StartChallengeCommand command);

  /** Un reto ya terminado no cambia (S-76). */
  Optional<Challenge> endChallenge(UUID userId, UUID operationId, EndChallengeCommand command);

  /** Gana el último recibido. Conserva el id del premio que ya tenía ese logro o reto. */
  Optional<Reward> saveReward(UUID userId, UUID operationId, SaveRewardCommand command);
}

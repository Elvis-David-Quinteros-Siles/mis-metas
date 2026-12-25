package com.mismetas.goal.application.port.out;

import com.mismetas.goal.domain.CheckIn;
import java.time.LocalDate;
import java.util.Optional;
import java.util.UUID;

public interface CheckInRepositoryPort {

  Optional<CheckIn> find(UUID userId, UUID goalId, LocalDate date);

  /** También es verdadero si el registro es de otra persona. */
  boolean idExists(UUID id);

  void save(CheckIn checkIn);
}

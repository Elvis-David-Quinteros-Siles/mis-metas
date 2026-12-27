package com.mismetas.goal.application.port.out;

import java.util.UUID;

/** Avisa de los días cumplidos de una meta que se elimina, en su misma transacción (S-65). */
public interface PurgedDaysPort {

  void add(UUID userId, int fulfilledDays, int revision);
}

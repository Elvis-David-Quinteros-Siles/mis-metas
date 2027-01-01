package com.mismetas.goal.domain;

import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;
import java.util.stream.LongStream;

/**
 * Parte de la vida a la que pertenecen las metas (RF-25). Quitarla borra el nombre y conserva la
 * fila: sus metas siguen apuntando a ella, y eso equivale a no tener área.
 *
 * @param style color e ícono de la app, de 0 a 11
 */
public record Area(UUID id, UUID userId, String name, int style, boolean removed, int revision) {

  /** Las que trae la app, con los mismos ids para todas las cuentas. */
  public static final Set<UUID> BUILT_IN =
      LongStream.rangeClosed(1, 6)
          .mapToObj(n -> new UUID(0x7000L, 0x8000000000000000L + n))
          .collect(Collectors.toUnmodifiableSet());

  private static final int MAX_NAME = 30;
  private static final int STYLES = 12;

  public Area {
    name = removed ? "" : GoalText.required("name", name, MAX_NAME);
    if (style < 0 || style >= STYLES) {
      throw new InvalidGoalException("style");
    }
  }

  public Area withRevision(int newRevision) {
    return new Area(id, userId, name, style, removed, newRevision);
  }

  @Override
  public String toString() {
    return "Area[oculto]";
  }
}

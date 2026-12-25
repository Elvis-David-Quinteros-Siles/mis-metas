package com.mismetas.auth.domain;

/** Qué hacer cuando llega un token de renovación. */
public enum RefreshDecision {
  /** Uso normal: se entrega el siguiente. */
  ROTATE,
  /** La respuesta anterior se perdió: se anula el token que no llegó y se entrega otro. */
  REPLACE_UNDELIVERED,
  /** Token vencido. */
  REJECT,
  /** Reutilización sospechosa: se cierran todas las sesiones de la familia. */
  REVOKE_FAMILY
}

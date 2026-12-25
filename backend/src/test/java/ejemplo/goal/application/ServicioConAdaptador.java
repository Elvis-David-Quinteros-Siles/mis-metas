package ejemplo.goal.application;

import ejemplo.goal.adapter.out.persistence.Persistencia;
import java.time.Instant;

public class ServicioConAdaptador {
  Persistencia persistencia;

  Instant hora() {
    return Instant.now();
  }
}

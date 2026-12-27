package com.mismetas;

import com.mismetas.auth.application.port.out.MailPort;
import com.mismetas.auth.domain.Email;
import java.util.List;
import java.util.concurrent.CopyOnWriteArrayList;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Primary;

/** Recibe los correos en memoria. */
@TestConfiguration(proxyBeanMethods = false)
public class BuzonDePrueba {

  /** {@code codigo} es nulo en el aviso de una cuenta que solo entra con Google. */
  public record Carta(String para, String codigo) {}

  public static class Buzon implements MailPort {

    private final List<Carta> cartas = new CopyOnWriteArrayList<>();
    public volatile boolean disponible = true;
    public volatile boolean falla;

    public List<Carta> de(String correo) {
      return cartas.stream().filter(c -> c.para().equals(correo)).toList();
    }

    @Override
    public boolean isAvailable() {
      return disponible;
    }

    @Override
    public void sendRecoveryCode(Email to, String code) {
      guardar(new Carta(to.value(), code));
    }

    @Override
    public void sendGoogleNotice(Email to) {
      guardar(new Carta(to.value(), null));
    }

    private void guardar(Carta carta) {
      if (falla) {
        throw new IllegalStateException("No se pudo enviar a " + carta);
      }
      cartas.add(carta);
    }
  }

  @Bean
  @Primary
  Buzon buzon() {
    return new Buzon();
  }
}

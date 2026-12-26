package com.mismetas.auth.adapter.out.google;

import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.mismetas.GoogleDePrueba;
import com.mismetas.auth.application.port.in.GoogleUnavailableException;
import java.net.URI;
import org.junit.jupiter.api.Test;

class GoogleIdTokensTest {

  private static final URI SIN_RESPUESTA = URI.create("http://127.0.0.1:1/claves");

  private final String token = new GoogleDePrueba().token("ana", "ana@gmail.com");

  @Test
  void rf01_8_sinIdentificadorDeClienteGoogleNoEstaDisponible() {
    var google = new GoogleIdTokens(new GoogleProperties("", SIN_RESPUESTA));
    assertThatThrownBy(() -> google.verify(token)).isInstanceOf(GoogleUnavailableException.class);
  }

  @Test
  void rf01_8_siNoSePuedenLeerLasClavesNoSeAceptaNiSeRechaza() {
    var google = new GoogleIdTokens(new GoogleProperties(GoogleDePrueba.CLIENTE, SIN_RESPUESTA));
    assertThatThrownBy(() -> google.verify(token)).isInstanceOf(GoogleUnavailableException.class);
  }
}

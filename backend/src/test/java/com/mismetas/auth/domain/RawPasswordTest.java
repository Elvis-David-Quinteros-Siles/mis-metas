package com.mismetas.auth.domain;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import org.junit.jupiter.api.Test;

class RawPasswordTest {

  @Test
  void rf01_1_admiteDe10A128Caracteres() {
    assertThat(new RawPassword("a".repeat(10)).value()).hasSize(10);
    assertThat(new RawPassword("a".repeat(128)).value()).hasSize(128);
  }

  @Test
  void rf01_1_rechazaFueraDeLosLimites() {
    assertThatThrownBy(() -> new RawPassword("a".repeat(9)))
        .isInstanceOf(InvalidPasswordException.class);
    assertThatThrownBy(() -> new RawPassword("a".repeat(129)))
        .isInstanceOf(InvalidPasswordException.class);
    assertThatThrownBy(() -> new RawPassword(null)).isInstanceOf(InvalidPasswordException.class);
  }

  @Test
  void rf01_1_respetaLosEspacios() {
    assertThat(new RawPassword(" mi clave larga ").value()).isEqualTo(" mi clave larga ");
  }

  @Test
  void rnf05_laContrasenaNoApareceAlImprimirla() {
    assertThat(new RawPassword("secreto-muy-largo").toString()).doesNotContain("secreto");
  }
}

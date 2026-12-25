package com.mismetas.auth.domain;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;

class EmailTest {

  @Test
  void rf01_1_quitaEspaciosYNoDistingueMayusculas() {
    assertThat(new Email("  Ana.Perez@Ejemplo.COM ")).isEqualTo(new Email("ana.perez@ejemplo.com"));
  }

  @ParameterizedTest
  @ValueSource(
      strings = {"", "ana", "ana@", "@ejemplo.com", "ana@ejemplo", "a na@ejemplo.com", "a@b@c.com"})
  void rf01_1_rechazaCorreosInvalidos(String texto) {
    assertThatThrownBy(() -> new Email(texto)).isInstanceOf(InvalidEmailException.class);
  }

  @Test
  void rf01_1_rechazaNuloYMasDe254Caracteres() {
    var dominio = "@ejemplo.com";
    assertThat(new Email("a".repeat(254 - dominio.length()) + dominio).value()).hasSize(254);
    assertThatThrownBy(() -> new Email("a".repeat(255 - dominio.length()) + dominio))
        .isInstanceOf(InvalidEmailException.class);
    assertThatThrownBy(() -> new Email(null)).isInstanceOf(InvalidEmailException.class);
  }

  @Test
  void rnf05_elCorreoNoApareceAlImprimirlo() {
    assertThat(new Email("ana@ejemplo.com").toString()).doesNotContain("ana");
  }
}

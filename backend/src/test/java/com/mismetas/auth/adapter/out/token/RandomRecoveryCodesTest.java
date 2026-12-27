package com.mismetas.auth.adapter.out.token;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.stream.Stream;
import org.junit.jupiter.api.Test;

class RandomRecoveryCodesTest {

  @Test
  void rf24_2_elCodigoTiene6CifrasYPuedeEmpezarEnCero() {
    var codigos = new RandomRecoveryCodes();
    var muestra = Stream.generate(codigos::generate).limit(1000).toList();
    assertThat(muestra).allMatch(c -> c.matches("[0-9]{6}")).anyMatch(c -> c.startsWith("0"));
    assertThat(muestra.stream().distinct().count()).isGreaterThan(900);
  }
}

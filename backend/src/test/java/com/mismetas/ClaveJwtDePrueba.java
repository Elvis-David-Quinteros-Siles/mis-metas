package com.mismetas;

import java.security.GeneralSecurityException;
import java.security.KeyPairGenerator;
import java.security.spec.ECGenParameterSpec;
import java.util.Base64;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.context.annotation.Bean;
import org.springframework.test.context.DynamicPropertyRegistrar;

/** Crea una clave nueva en cada ejecución: ninguna clave vive en el repositorio. */
@TestConfiguration(proxyBeanMethods = false)
public class ClaveJwtDePrueba {

  @Bean
  DynamicPropertyRegistrar claveJwt() throws GeneralSecurityException {
    var generador = KeyPairGenerator.getInstance("EC");
    generador.initialize(new ECGenParameterSpec("secp256r1"));
    var clave = generador.generateKeyPair().getPrivate().getEncoded();
    var texto = Base64.getEncoder().encodeToString(clave);
    return registro -> registro.add("mismetas.jwt.private-key", () -> texto);
  }
}

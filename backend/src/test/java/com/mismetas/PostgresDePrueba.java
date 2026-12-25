package com.mismetas;

import java.util.Map;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.boot.testcontainers.service.connection.ServiceConnection;
import org.springframework.context.annotation.Bean;
import org.testcontainers.postgresql.PostgreSQLContainer;

@TestConfiguration(proxyBeanMethods = false)
public class PostgresDePrueba {

  @Bean
  @ServiceConnection
  PostgreSQLContainer postgres() {
    // La base de pruebas vive en memoria: es desechable y así no depende de la velocidad del disco.
    return new PostgreSQLContainer("postgres:18.7-alpine")
        .withTmpFs(Map.of("/var/lib/postgresql", "rw"));
  }
}

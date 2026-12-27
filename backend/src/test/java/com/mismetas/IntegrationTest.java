package com.mismetas;

import java.lang.annotation.ElementType;
import java.lang.annotation.Retention;
import java.lang.annotation.RetentionPolicy;
import java.lang.annotation.Target;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.context.annotation.Import;

/** Todas comparten la misma aplicación y la misma base, para arrancarlas una sola vez. */
@Target(ElementType.TYPE)
@Retention(RetentionPolicy.RUNTIME)
@SpringBootTest(
    properties = {"mismetas.photos.folder=build/tmp/fotos-de-prueba", "mismetas.ai.provider=fake"})
@AutoConfigureMockMvc
@Import({PostgresDePrueba.class, ClaveJwtDePrueba.class, GoogleDePrueba.class, BuzonDePrueba.class})
public @interface IntegrationTest {}

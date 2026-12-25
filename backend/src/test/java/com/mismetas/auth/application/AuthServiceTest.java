package com.mismetas.auth.application;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.mismetas.auth.application.port.in.AuthTokens;
import com.mismetas.auth.application.port.in.EmailTakenException;
import com.mismetas.auth.application.port.in.InvalidTimeZoneException;
import com.mismetas.auth.application.service.AuthService;
import com.mismetas.auth.domain.InvalidPasswordException;
import java.time.Duration;
import org.junit.jupiter.api.Test;

class AuthServiceTest {

  private static final String CORREO = "ana@ejemplo.com";
  private static final String CLAVE = "una clave larga";
  private static final String ZONA = "America/La_Paz";

  private final AuthFakes fakes = new AuthFakes();
  private final AuthService servicio = fakes.service();

  @Test
  void rf01_1_registrarseCreaLaCuentaEIniciaLaSesion() {
    var tokens = servicio.register(CORREO, CLAVE, ZONA);

    var usuario = fakes.users.values().iterator().next();
    assertThat(usuario.timeZone().getId()).isEqualTo(ZONA);
    assertThat(usuario.passwordHash()).doesNotContain(CLAVE);
    assertThat(tokens.accessToken()).isEqualTo("jwt-" + usuario.id());
    assertThat(tokens.accessExpiresAt()).isEqualTo(fakes.now.plus(Duration.ofMinutes(15)));
    assertThat(fakes.sessions).hasSize(1);
  }

  @Test
  void rf01_1_soloSeGuardaElHashDelToken() {
    var tokens = servicio.register(CORREO, CLAVE, ZONA);
    var sesion = fakes.sessions.values().iterator().next();
    assertThat(sesion.tokenHash()).isNotEqualTo(tokens.refreshToken());
  }

  @Test
  void rf01_1_noSeRepiteUnCorreoAunqueCambienLasMayusculas() {
    servicio.register(CORREO, CLAVE, ZONA);
    assertThatThrownBy(() -> servicio.register("ANA@ejemplo.com", CLAVE, ZONA))
        .isInstanceOf(EmailTakenException.class);
  }

  @Test
  void rf01_1_rechazaContrasenaCortaYZonaDesconocida() {
    assertThatThrownBy(() -> servicio.register(CORREO, "corta", ZONA))
        .isInstanceOf(InvalidPasswordException.class);
    assertThatThrownBy(() -> servicio.register(CORREO, CLAVE, "Marte/Base"))
        .isInstanceOf(InvalidTimeZoneException.class);
    assertThatThrownBy(() -> servicio.register(CORREO, CLAVE, null))
        .isInstanceOf(InvalidTimeZoneException.class);
    assertThat(fakes.users).isEmpty();
  }

  @Test
  void rf01_2_correoYContrasenaIncorrectosDanLaMismaRespuesta() {
    servicio.register(CORREO, CLAVE, ZONA);
    assertThat(servicio.login(CORREO, "otra clave larga")).isEmpty();
    assertThat(servicio.login("nadie@ejemplo.com", CLAVE)).isEmpty();
    assertThat(servicio.login("no es un correo", CLAVE)).isEmpty();
    assertThat(servicio.login(CORREO, "corta")).isEmpty();
    assertThat(servicio.login(null, null)).isEmpty();
    assertThat(servicio.login(CORREO, CLAVE)).isPresent();
  }

  @Test
  void rf01_2_unCorreoDesconocidoCuestaElMismoTrabajo() {
    servicio.register(CORREO, CLAVE, ZONA);
    fakes.hashChecks = 0;
    servicio.login("nadie@ejemplo.com", CLAVE);
    assertThat(fakes.hashChecks).isEqualTo(1);
  }

  @Test
  void rf01_3_renovarEntregaTokensNuevos() {
    var primero = servicio.register(CORREO, CLAVE, ZONA);
    var segundo = renovar(primero);
    var tercero = renovar(segundo);
    assertThat(tercero.refreshToken())
        .isNotEqualTo(segundo.refreshToken())
        .isNotEqualTo(primero.refreshToken());
  }

  @Test
  void rf01_4_unTokenDesconocidoOVencidoSeRechaza() {
    var tokens = servicio.register(CORREO, CLAVE, ZONA);
    assertThat(servicio.refresh("inventado")).isEmpty();
    assertThat(servicio.refresh(null)).isEmpty();
    fakes.now = fakes.now.plus(Duration.ofDays(30));
    assertThat(servicio.refresh(tokens.refreshToken())).isEmpty();
  }

  @Test
  void rf01_7_siSePerdioLaRespuestaElReintentoFuncionaYAnulaElNoRecibido() {
    var primero = servicio.register(CORREO, CLAVE, ZONA);
    var perdido = renovar(primero);
    fakes.now = fakes.now.plusSeconds(10);
    var recibido = renovar(primero);

    assertThat(recibido.refreshToken()).isNotEqualTo(perdido.refreshToken());
    assertThat(renovar(recibido)).isNotNull();
    assertThat(servicio.refresh(perdido.refreshToken())).isEmpty();
  }

  @Test
  void rf01_7_reutilizarTardeRevocaTodaLaFamilia() {
    var primero = servicio.register(CORREO, CLAVE, ZONA);
    var segundo = renovar(primero);
    fakes.now = fakes.now.plusSeconds(31);

    assertThat(servicio.refresh(primero.refreshToken())).isEmpty();
    assertThat(servicio.refresh(segundo.refreshToken())).isEmpty();
  }

  @Test
  void rf01_7_otroInicioDeSesionNoSeVeAfectado() {
    var telefono1 = servicio.register(CORREO, CLAVE, ZONA);
    var telefono2 = servicio.login(CORREO, CLAVE).orElseThrow();
    renovar(telefono1);
    fakes.now = fakes.now.plusSeconds(31);
    assertThat(servicio.refresh(telefono1.refreshToken())).isEmpty();
    assertThat(servicio.refresh(telefono2.refreshToken())).isPresent();
  }

  @Test
  void rf01_5_cerrarSesionLaRevocaYSePuedeRepetir() {
    var telefono1 = servicio.register(CORREO, CLAVE, ZONA);
    var telefono2 = servicio.login(CORREO, CLAVE).orElseThrow();

    servicio.logout(telefono1.refreshToken());
    servicio.logout(telefono1.refreshToken());
    servicio.logout("inventado");
    servicio.logout(null);

    assertThat(servicio.refresh(telefono1.refreshToken())).isEmpty();
    assertThat(servicio.refresh(telefono2.refreshToken())).isPresent();
  }

  private AuthTokens renovar(AuthTokens tokens) {
    return servicio.refresh(tokens.refreshToken()).orElseThrow();
  }
}

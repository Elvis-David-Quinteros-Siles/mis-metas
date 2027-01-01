package com.mismetas.arquitectura;

import static org.assertj.core.api.Assertions.assertThat;

import com.tngtech.archunit.core.domain.JavaClasses;
import com.tngtech.archunit.core.importer.ClassFileImporter;
import com.tngtech.archunit.lang.ArchRule;
import org.junit.jupiter.api.Test;

/** Comprueba que cada regla falla de verdad con las clases incorrectas del paquete ejemplo. */
class ReglasDetectanViolacionesTest {

  private static final JavaClasses EJEMPLOS = new ClassFileImporter().importPackages("ejemplo");

  @Test
  void t003_detectaDominioConSpring() {
    comprobar(ReglasDeCapas.DOMINIO_SOLO_JAVA, "DominioConSpring");
  }

  @Test
  void t003_detectaAplicacionQueUsaUnAdaptador() {
    comprobar(ReglasDeCapas.APLICACION_SOLO_DOMINIO_Y_PUERTOS, "ServicioConAdaptador");
  }

  @Test
  void t003_detectaAdaptadorQueUsaOtro() {
    comprobar(ReglasDeCapas.ADAPTADORES_INDEPENDIENTES, "ControladorConPersistencia");
  }

  @Test
  void t003_detectaHoraSinReloj() {
    comprobar(ReglasDeCapas.HORA_SOLO_DESDE_EL_RELOJ, "ServicioConAdaptador");
  }

  @Test
  void p37_detectaIaQueUsaLoPlaneado() {
    comprobar(ReglasDeCapas.IA_SIN_LO_PLANEADO, "IaConTareas");
  }

  private static void comprobar(ArchRule regla, String claseIncorrecta) {
    var resultado = regla.evaluate(EJEMPLOS);
    assertThat(resultado.hasViolation()).isTrue();
    assertThat(resultado.getFailureReport().toString()).contains(claseIncorrecta);
  }
}

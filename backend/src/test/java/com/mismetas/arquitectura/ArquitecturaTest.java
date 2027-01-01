package com.mismetas.arquitectura;

import com.tngtech.archunit.core.importer.ImportOption;
import com.tngtech.archunit.junit.AnalyzeClasses;
import com.tngtech.archunit.junit.ArchTest;
import com.tngtech.archunit.lang.ArchRule;

@AnalyzeClasses(packages = "com.mismetas", importOptions = ImportOption.DoNotIncludeTests.class)
class ArquitecturaTest {

  @ArchTest static final ArchRule dominio = ReglasDeCapas.DOMINIO_SOLO_JAVA;
  @ArchTest static final ArchRule aplicacion = ReglasDeCapas.APLICACION_SOLO_DOMINIO_Y_PUERTOS;
  @ArchTest static final ArchRule adaptadores = ReglasDeCapas.ADAPTADORES_INDEPENDIENTES;
  @ArchTest static final ArchRule reloj = ReglasDeCapas.HORA_SOLO_DESDE_EL_RELOJ;
  @ArchTest static final ArchRule ia = ReglasDeCapas.IA_SIN_LO_PLANEADO;
}

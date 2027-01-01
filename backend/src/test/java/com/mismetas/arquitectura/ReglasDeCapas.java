package com.mismetas.arquitectura;

import static com.tngtech.archunit.core.domain.JavaClass.Predicates.resideInAPackage;
import static com.tngtech.archunit.core.domain.properties.HasName.Predicates.name;
import static com.tngtech.archunit.core.domain.properties.HasOwner.Predicates.With.owner;
import static com.tngtech.archunit.lang.syntax.ArchRuleDefinition.classes;
import static com.tngtech.archunit.lang.syntax.ArchRuleDefinition.noClasses;
import static com.tngtech.archunit.library.dependencies.SlicesRuleDefinition.slices;

import com.tngtech.archunit.core.domain.JavaCall;
import com.tngtech.archunit.lang.ArchRule;

/** Reglas de plan.md. Los patrones sirven para el código real y para los ejemplos de prueba. */
final class ReglasDeCapas {

  static final ArchRule DOMINIO_SOLO_JAVA =
      classes()
          .that()
          .resideInAPackage("..domain..")
          .should()
          .onlyDependOnClassesThat()
          .resideInAnyPackage("java..", "..domain..")
          .allowEmptyShould(true);

  static final ArchRule APLICACION_SOLO_DOMINIO_Y_PUERTOS =
      classes()
          .that()
          .resideInAPackage("..application..")
          .should()
          .onlyDependOnClassesThat()
          .resideInAnyPackage(
              "java..",
              "..domain..",
              "..application..",
              "org.springframework.transaction.annotation..")
          .allowEmptyShould(true);

  static final ArchRule ADAPTADORES_INDEPENDIENTES =
      slices()
          .matching("..(*).adapter.(*).(*)..")
          .should()
          .notDependOnEachOther()
          .allowEmptyShould(true);

  static final ArchRule HORA_SOLO_DESDE_EL_RELOJ =
      noClasses()
          .that()
          .resideOutsideOfPackage("..adapter.out.clock..")
          .should()
          .callMethodWhere(
              JavaCall.Predicates.target(name("now"))
                  .and(JavaCall.Predicates.target(owner(resideInAPackage("java.time..")))))
          .orShould()
          .callMethod(System.class, "currentTimeMillis")
          .allowEmptyShould(true);

  /** La IA no recibe tareas, pasos, fechas ni notas (P-37). */
  static final ArchRule IA_SIN_LO_PLANEADO =
      noClasses()
          .that()
          .resideInAPackage("..ai..")
          .should()
          .dependOnClassesThat()
          .resideInAnyPackage("..planner..", "..journal..")
          .allowEmptyShould(true);

  private ReglasDeCapas() {}
}

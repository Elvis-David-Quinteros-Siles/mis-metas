package com.mismetas;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import org.junit.jupiter.api.Test;

/**
 * La app 8 (0.1.0) sigue instalada en los teléfonos: sus operaciones exactas están en {@code
 * app-8.json}, que no se edita. Un valor nuevo en un tipo que ya conoce la dejaría sin sincronizar.
 */
class CompatibilidadApp8Test extends AppPublicada {

  private static final String LUNES = "2026-01-05";

  CompatibilidadApp8Test() {
    super("app-8.json");
  }

  @Test
  void rnf10_losTiposQueConoceNoCrecen() throws Exception {
    var conocidos =
        Map.of(
            "DayPart", "MORNING AFTERNOON NIGHT ANYTIME",
            "Weekday", "MON TUE WED THU FRI SAT SUN",
            "CheckInStatus", "DONE MINIMAL NONE",
            "ErrorCode", "VALIDATION NOT_FOUND CONFLICT AI_LIMIT AI_UNAVAILABLE");
    comprobarQueNoCrecen(conocidos);
  }

  @Test
  void rnf10_todasSusOperacionesFuncionan() throws Exception {
    crear();
    var editar = new HashMap<String, Object>(Map.of("id", meta, "baseRevision", 1));
    editar.put("text", "Leer 10 páginas");
    editar.put("days", List.of("MON", "WED"));
    editar.put("effectiveFrom", LUNES);
    editar.put("cue", null);
    assertThat(leer(operar("updateGoal", editar), "updateGoal.goal.text"))
        .isEqualTo("Leer 10 páginas");
    assertThat(leer(marcar("DONE"), "recordCheckIn.checkIn.status")).isEqualTo("DONE");
    assertThat(leer(porId("deleteGoal"), "deleteGoal.goal.deletedAt")).isNotNull();
    assertThat(leer(porId("restoreGoal"), "restoreGoal.goal.deletedAt")).isNull();
    var avisos =
        Map.<String, Object>of(
            "morningTime",
            "07:40",
            "morningEnabled",
            true,
            "eveningTime",
            "21:00",
            "eveningEnabled",
            false);
    operar("updateReminders", avisos);
    enviar("updateTimeZone", Map.of("timeZone", "America/Lima"));
    enviar("suggestGoals", Map.of("input", Map.of("wish", "Leer más", "availableAt", "NIGHT")));
    enviar("improveGoal", Map.of("input", Map.of("text", "Leer")));

    var cambios = cambios();
    assertThat(leer(cambios, "changes.goals[0].id")).isEqualTo(meta);
    assertThat(leer(cambios, "changes.checkIns[0].status")).isEqualTo("DONE");
    assertThat(leer(cambios, "changes.reminders.morningTime")).asString().startsWith("07:40");
    assertThat(leer(cambios, "changes.hasMore")).isEqualTo(false);
    assertThat(
            leer(enviar("deleteAccount", Map.of("password", "una clave larga")), "deleteAccount"))
        .isEqualTo(true);
  }

  @Test
  void rnf10_noBorraLoQueNoConoce() throws Exception {
    crear();
    peticion(
        "/graphql",
        mutacion(
            "updateGoal",
            "UpdateGoalInput",
            Map.of("id", meta, "baseRevision", 1, "restartedOn", LUNES)));
    peticion(
        "/graphql",
        mutacion("setRestDay", "RestDayInput", Map.of("localDate", LUNES, "resting", true)));
    var omitir =
        Map.of(
            "id",
            UUID.randomUUID().toString(),
            "goalId",
            meta,
            "localDate",
            LUNES,
            "status",
            "NONE",
            "skipped",
            true);
    peticion("/graphql", mutacion("recordCheckIn", "CheckInInput", omitir));

    // Ve «Hoy no puedo» como un día sin marcar (S-73).
    assertThat(leer(cambios(), "changes.checkIns[0].status")).isEqualTo("NONE");
    operar("updateGoal", Map.of("id", meta, "baseRevision", 2, "text", "Leer más"));
    porId("deleteGoal");
    porId("restoreGoal");
    var todo =
        peticion(
            "/graphql",
            Map.of(
                "query",
                "{ changes(sinceRevision: 0) { goals { text restartedOn } restDays { resting } } }"));
    assertThat(leer(todo, "changes.goals[0].text")).isEqualTo("Leer más");
    assertThat(leer(todo, "changes.goals[0].restartedOn")).isEqualTo(LUNES);
    assertThat(leer(todo, "changes.restDays[0].resting")).isEqualTo(true);
  }

  private String crear() throws Exception {
    var entrada = new HashMap<String, Object>(Map.of("id", meta, "text", "Leer"));
    entrada.put("days", List.of("MON", "FRI"));
    entrada.put("effectiveFrom", LUNES);
    entrada.put("dayPart", "NIGHT");
    entrada.put("cue", "La cena");
    entrada.put("why", null);
    entrada.put("minimalVersion", "Una página");
    return operar("createGoal", entrada);
  }

  private String marcar(String estado) throws Exception {
    return operar(
        "recordCheckIn",
        Map.of(
            "id", UUID.randomUUID().toString(),
            "goalId", meta,
            "localDate", LUNES,
            "status", estado));
  }
}

package com.mismetas;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import org.junit.jupiter.api.Test;

/** La app 13 (0.2.0) sigue instalada en los teléfonos mientras se publica la versión 3. */
class CompatibilidadApp13Test extends AppPublicada {

  private static final String LUNES = "2026-01-05";

  CompatibilidadApp13Test() {
    super("app-13.json");
  }

  @Test
  void rnf14_losTiposQueConoceNoCrecen() throws Exception {
    comprobarQueNoCrecen(
        Map.of(
            "DayPart", "MORNING AFTERNOON NIGHT ANYTIME",
            "Weekday", "MON TUE WED THU FRI SAT SUN",
            "CheckInStatus", "DONE MINIMAL NONE",
            "ErrorCode", "VALIDATION NOT_FOUND CONFLICT AI_LIMIT AI_UNAVAILABLE",
            "ChallengeEnd", "FINISHED LEFT",
            "ChatAuthor", "PERSON COACH"));
  }

  @Test
  void rnf14_susMetasYRegistrosFuncionan() throws Exception {
    crear(Map.of("target", 8, "unit", "vasos", "important", true));
    operar(
        "updateGoal",
        Map.of(
            "id",
            meta,
            "baseRevision",
            1,
            "days",
            List.of("MON", "WED"),
            "effectiveFrom",
            LUNES,
            "target",
            10,
            "restartedOn",
            LUNES));
    operar("recordCheckIn", dia(Map.of("status", "NONE", "skipped", true)));
    assertThat(leer(operar("addAmount", dia(Map.of("delta", 3))), "addAmount.checkIn.amount"))
        .isEqualTo(3);
    operar("setRestDay", Map.of("localDate", LUNES, "resting", true));
    porId("deleteGoal");
    porId("restoreGoal");

    var cambios = cambios();
    assertThat(leer(cambios, "changes.goals[0].target")).isEqualTo(10);
    assertThat(leer(cambios, "changes.goals[0].restartedOn")).isEqualTo(LUNES);
    assertThat(leer(cambios, "changes.checkIns[0].skipped")).isEqualTo(false);
    assertThat(leer(cambios, "changes.restDays[0].resting")).isEqualTo(true);
    assertThat(leer(cambios, "changes.hasMore")).isEqualTo(false);
  }

  @Test
  void rnf14_entiendeUnaPausaYAlCambiarLosDiasLaReanuda() throws Exception {
    crear(Map.of());
    var pausa = Map.of("id", meta, "baseRevision", 1, "pause", Map.of("from", LUNES));
    peticion("/graphql", mutacion("updateGoal", "UpdateGoalInput", pausa));
    assertThat(leer(cambios(), "changes.goals[0].schedules[0].days")).isEqualTo(List.of());
    assertThat(leer(cambios(), "changes.goals[0].schedules[1].days"))
        .isEqualTo(List.of("MON", "FRI"));

    operar("updateGoal", Map.of("id", meta, "baseRevision", 2, "text", "Leer más"));
    assertThat(leer(cambios(), "changes.goals[0].schedules.length()")).isEqualTo(2);
    var dias = Map.of("id", meta, "baseRevision", 3, "days", List.of("TUE"));
    var cambio = new HashMap<String, Object>(dias);
    cambio.put("effectiveFrom", LUNES);
    operar("updateGoal", cambio);
    assertThat(leer(cambios(), "changes.goals[0].schedules.length()")).isEqualTo(1);
    assertThat(leer(cambios(), "changes.goals[0].schedules[0].days")).isEqualTo(List.of("TUE"));
  }

  @Test
  void rnf14_cambiarLosDiasDeUnaMetaSemanalLaDejaEnDiasFijos() throws Exception {
    nueva(Map.of("weeklyTimes", 3));
    assertThat(leer(cambios(), "changes.goals[0].schedules[0].days")).asList().hasSize(7);
    operar("updateGoal", Map.of("id", meta, "baseRevision", 1, "text", "Correr"));
    assertThat(leer(ritmo(), "changes.goals[0].schedules[0].weeklyTimes")).isEqualTo(3);
    operar(
        "updateGoal",
        Map.of("id", meta, "baseRevision", 2, "days", List.of("TUE"), "effectiveFrom", LUNES));
    assertThat(leer(ritmo(), "changes.goals[0].schedules[0].weeklyTimes")).isNull();
    assertThat(leer(ritmo(), "changes.goals[0].schedules[0].days")).isEqualTo(List.of("TUE"));
  }

  @Test
  void rnf14_cambiarLaCantidadConservaLaSubidaSoloSiTieneSentido() throws Exception {
    nueva(Map.of("durationMinutes", 10, "ramp", Map.of("to", 30, "by", 5, "since", LUNES)));
    operar("updateGoal", Map.of("id", meta, "baseRevision", 1, "durationMinutes", 20));
    assertThat(leer(ritmo(), "changes.goals[0].ramp.to")).isEqualTo(30);
    operar("updateGoal", Map.of("id", meta, "baseRevision", 2, "durationMinutes", 30));
    assertThat(leer(ritmo(), "changes.goals[0].ramp")).isNull();
  }

  /** Creada desde la app 14. */
  private void nueva(Map<String, Object> datos) throws Exception {
    var entrada = new HashMap<String, Object>(datos);
    entrada.putAll(Map.of("id", meta, "text", "Leer", "effectiveFrom", LUNES));
    entrada.put("days", List.of("MON", "TUE", "WED", "THU", "FRI", "SAT", "SUN"));
    var respuesta = peticion("/graphql", mutacion("createGoal", "CreateGoalInput", entrada));
    assertThat(leer(respuesta, "createGoal.errors.length()")).isEqualTo(0);
  }

  private String ritmo() throws Exception {
    var consulta =
        """
        { changes(sinceRevision: 0) {
          goals { ramp { to } schedules { days weeklyTimes } } } }
        """;
    return peticion("/graphql", Map.of("query", consulta));
  }

  @Test
  void rnf14_susRetosPremiosYAvisosFuncionan() throws Exception {
    crear(Map.of("durationMinutes", 20));
    var reto = UUID.randomUUID().toString();
    operar("startChallenge", Map.of("id", reto, "goalId", meta, "days", 21, "startedOn", LUNES));
    operar(
        "saveReward",
        Map.of(
            "id",
            UUID.randomUUID().toString(),
            "goalId",
            meta,
            "challengeId",
            reto,
            "text",
            "Ir al cine"));
    operar("endChallenge", Map.of("id", reto, "end", "LEFT", "endedOn", LUNES));
    operar(
        "updateReminders",
        Map.of(
            "morningTime",
            "07:40",
            "morningEnabled",
            true,
            "eveningTime",
            "21:00",
            "eveningEnabled",
            false));

    var cambios = cambios();
    assertThat(leer(cambios, "changes.challenges[0].end")).isEqualTo("LEFT");
    assertThat(leer(cambios, "changes.rewards[0].text")).isEqualTo("Ir al cine");
    assertThat(leer(cambios, "changes.reminders.morningTime")).asString().startsWith("07:40");
  }

  @Test
  void rnf14_suIaYSuCuentaFuncionan() throws Exception {
    crear(Map.of());
    enviar("updateTimeZone", Map.of("timeZone", "America/Lima"));
    enviar("suggestGoals", Map.of("input", Map.of("wish", "Leer más", "availableAt", "NIGHT")));
    enviar("improveGoal", Map.of("input", Map.of("text", "Leer")));
    var historial = List.of(Map.of("author", "PERSON", "text", "Hola"));
    enviar("chat", Map.of("message", "Quiero leer más", "history", historial));
    enviar("summarizeWeek", Map.of());
    enviar("planDay", Map.of("minutes", 30));
    assertThat(leer(enviar("coachRemaining", Map.of()), "coachRemaining")).isNotNull();
    assertThat(
            leer(enviar("deleteAccount", Map.of("password", "una clave larga")), "deleteAccount"))
        .isEqualTo(true);
  }

  private void crear(Map<String, Object> medida) throws Exception {
    var entrada = new HashMap<String, Object>(medida);
    entrada.putAll(Map.of("id", meta, "text", "Leer", "dayPart", "NIGHT"));
    entrada.putAll(Map.of("days", List.of("MON", "FRI"), "effectiveFrom", LUNES));
    operar("createGoal", entrada);
  }

  private Map<String, Object> dia(Map<String, Object> cambio) {
    var entrada = new HashMap<String, Object>(cambio);
    entrada.putAll(Map.of("id", UUID.randomUUID().toString(), "goalId", meta, "localDate", LUNES));
    return entrada;
  }
}

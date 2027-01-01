package com.mismetas.ai.application.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.mismetas.ai.application.port.in.CompanionReply.Status;
import com.mismetas.ai.application.port.in.CompanionUseCase.DayStep;
import com.mismetas.ai.application.port.out.AiUsagePort;
import com.mismetas.ai.application.port.out.CoachUnavailableException;
import com.mismetas.ai.application.port.out.CompanionPort;
import com.mismetas.ai.domain.ChatAnswer;
import com.mismetas.ai.domain.ChatAnswer.NeedsSupport;
import com.mismetas.ai.domain.ChatAnswer.Proposal;
import com.mismetas.ai.domain.ChatAnswer.Reply;
import com.mismetas.ai.domain.ChatMessage;
import com.mismetas.ai.domain.ChatMessage.Author;
import com.mismetas.ai.domain.CompanionContext;
import com.mismetas.ai.domain.Conversation;
import com.mismetas.ai.domain.GoalSuggestion;
import com.mismetas.ai.domain.PlannedGoal;
import com.mismetas.ai.domain.WeekSummary;
import com.mismetas.goal.application.port.out.GoalWeekPort;
import com.mismetas.goal.domain.CheckIn;
import com.mismetas.goal.domain.DayPart;
import com.mismetas.goal.domain.Goal;
import com.mismetas.goal.domain.GoalDetails;
import com.mismetas.goal.domain.InvalidGoalException;
import com.mismetas.goal.domain.Measure;
import com.mismetas.goal.domain.Rhythm;
import java.time.DayOfWeek;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.Collections;
import java.util.EnumSet;
import java.util.List;
import java.util.Set;
import java.util.UUID;
import java.util.function.Supplier;
import org.junit.jupiter.api.Test;

class CompanionServiceTest {

  private static final UUID ANA = UUID.randomUUID();
  private static final LocalDate HOY = LocalDate.parse("2026-12-25");
  private static final Conversation HOLA = conversacion("Hola", 0);
  private static final GoalSuggestion IDEA =
      GoalSuggestion.improved("Leer 10 páginas", "Al cenar", "1 página");

  private final Goal leer = meta("Leer", "Una página");
  private final Goal correr = meta("Correr", null);
  private List<Goal> metas = List.of(leer, correr);
  private int usadas;
  private int preguntas;
  private Supplier<Object> ia = () -> new Reply("Hola", List.of());

  private final CompanionService service =
      new CompanionService(
          new Ia(),
          new Semana(),
          new Uso(),
          persona -> ZoneId.of("America/La_Paz"),
          () -> Instant.parse("2026-12-26T03:30:00Z"),
          2);

  @Test
  void rf23_7_cadaPreguntaUsaUnaConsultaDelMismoLimite() {
    assertThat(service.chat(ANA, HOLA).remainingToday()).isEqualTo(1);
    ia = () -> new WeekSummary("Bien", "Sigue");
    assertThat(service.summarizeWeek(ANA).remainingToday()).isZero();
    assertThat(service.planDay(ANA, 30).status()).isEqualTo(Status.LIMIT);
    assertThat(service.chat(ANA, HOLA).status()).isEqualTo(Status.LIMIT);
    assertThat(preguntas).isEqualTo(2);
  }

  @Test
  void rf23_8_siLaIaFallaNoSeDescuenta() {
    ia =
        () -> {
          throw new CoachUnavailableException();
        };
    assertThat(service.chat(ANA, HOLA).status()).isEqualTo(Status.UNAVAILABLE);
    assertThat(service.summarizeWeek(ANA).status()).isEqualTo(Status.UNAVAILABLE);
    var orden = service.planDay(ANA, 30);
    assertThat(orden.status()).isEqualTo(Status.UNAVAILABLE);
    assertThat(orden.remainingToday()).isEqualTo(2);
  }

  @Test
  void rf23_4_unMensajeDePeligroNoTraePropuestas() {
    ia = NeedsSupport::new;
    var respuesta = service.chat(ANA, HOLA);
    assertThat(respuesta.status()).isEqualTo(Status.NEEDS_SUPPORT);
    assertThat(respuesta.value()).isNull();
  }

  @Test
  void rf23_3_unaMetaInventadaSeDescarta() {
    ia =
        () ->
            new Reply(
                "Mira",
                List.of(new Proposal(9, IDEA), new Proposal(2, IDEA), new Proposal(null, IDEA)));
    var propuestas = service.chat(ANA, HOLA).value().proposals();
    assertThat(propuestas).extracting(p -> p.goalId()).containsExactly(correr.id(), null);
    // Un cambio conserva los días y el momento de la meta.
    assertThat(propuestas.getFirst().suggestion().days()).containsExactly(DayOfWeek.FRIDAY);
    assertThat(propuestas.getFirst().suggestion().dayPart()).isEqualTo(DayPart.NIGHT);
  }

  @Test
  void s104_elCambioDeUnaMetaConCantidadODuracionConservaSuTexto() {
    metas =
        List.of(
            meta("Leer", null, new Measure(10, "páginas", null)),
            meta("Caminar", null, new Measure(null, null, 20)));
    ia = () -> new Reply("Mira", List.of(new Proposal(1, IDEA), new Proposal(2, IDEA)));
    var cambios = service.chat(ANA, HOLA).value().proposals();
    assertThat(cambios).extracting(p -> p.suggestion().text()).containsExactly("Leer", "Caminar");
    assertThat(cambios)
        .extracting(p -> p.suggestion().minimalVersion())
        .containsOnly(IDEA.minimalVersion());
  }

  @Test
  void rf23_6_elOrdenTraeCadaMetaUnaVez() {
    ia =
        () ->
            List.of(
                new PlannedGoal(2, true),
                new PlannedGoal(0, false),
                new PlannedGoal(7, false),
                new PlannedGoal(2, false));
    // «Correr» no tiene versión mínima; «Leer» se había olvidado.
    assertThat(service.planDay(ANA, 30).value())
        .containsExactly(new DayStep(correr.id(), false), new DayStep(leer.id(), false));
  }

  @Test
  void rf23_6_unOrdenSinNingunaMetaRealEsUnaFalla() {
    ia = () -> List.of(new PlannedGoal(7, false));
    var orden = service.planDay(ANA, 30);
    assertThat(orden.status()).isEqualTo(Status.UNAVAILABLE);
    assertThat(orden.remainingToday()).isEqualTo(2);
  }

  @Test
  void rf23_7_sinMetasNoSeGastaUnaConsulta() {
    metas = List.of();
    assertThat(service.summarizeWeek(ANA).status()).isEqualTo(Status.UNAVAILABLE);
    assertThat(service.planDay(ANA, 30).value()).isEmpty();
    assertThat(preguntas).isZero();
    assertThat(service.remainingToday(ANA)).isEqualTo(2);
  }

  @Test
  void rf23_2_losDatosInvalidosNoGastanUnaConsulta() {
    assertThat(conversacion("a".repeat(500), 10).history()).hasSize(10);
    assertThatThrownBy(() -> conversacion("a".repeat(501), 0))
        .isInstanceOf(InvalidGoalException.class);
    assertThatThrownBy(() -> conversacion("Hola", 11)).isInstanceOf(InvalidGoalException.class);
    assertThatThrownBy(() -> service.planDay(ANA, 0)).isInstanceOf(InvalidGoalException.class);
    assertThatThrownBy(() -> service.planDay(ANA, 721)).isInstanceOf(InvalidGoalException.class);
    assertThat(usadas).isZero();
  }

  private static Conversation conversacion(String mensaje, int anteriores) {
    return new Conversation(
        Collections.nCopies(anteriores, new ChatMessage(Author.COACH, "Dime")),
        new ChatMessage(Author.PERSON, mensaje));
  }

  private static Goal meta(String texto, String minima) {
    return meta(texto, minima, Measure.NONE);
  }

  private static Goal meta(String texto, String minima, Measure medida) {
    var detalles =
        new GoalDetails(
            texto, DayPart.NIGHT, null, null, minima, null, medida, false, null, false, null);
    return Goal.create(
        UUID.randomUUID(),
        ANA,
        detalles,
        Rhythm.on(EnumSet.of(DayOfWeek.FRIDAY)),
        HOY.minusDays(9),
        HOY);
  }

  private class Ia implements CompanionPort {

    @SuppressWarnings("unchecked")
    private <T> T responder() {
      preguntas++;
      return (T) ia.get();
    }

    @Override
    public ChatAnswer chat(CompanionContext context, Conversation conversation) {
      return responder();
    }

    @Override
    public WeekSummary summarizeWeek(CompanionContext context) {
      return responder();
    }

    @Override
    public List<PlannedGoal> planDay(CompanionContext context, int minutes) {
      return responder();
    }
  }

  private class Semana implements GoalWeekPort {
    @Override
    public List<Goal> activeGoals(UUID userId) {
      return metas;
    }

    @Override
    public List<CheckIn> checkIns(UUID userId, LocalDate from, LocalDate to) {
      // En La Paz todavía es 25.
      assertThat(to).isEqualTo(HOY);
      assertThat(from).isEqualTo(HOY.minusDays(6));
      return List.of();
    }

    @Override
    public Set<LocalDate> restDays(UUID userId, LocalDate from, LocalDate to) {
      return Set.of();
    }
  }

  private class Uso implements AiUsagePort {
    @Override
    public boolean take(UUID userId, LocalDate date, int limit) {
      return usadas < limit && ++usadas > 0;
    }

    @Override
    public void giveBack(UUID userId, LocalDate date) {
      usadas--;
    }

    @Override
    public int used(UUID userId, LocalDate date) {
      return usadas;
    }
  }
}

package com.mismetas.ai.application.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.mismetas.ai.application.port.in.CoachReply.Status;
import com.mismetas.ai.application.port.out.AiUsagePort;
import com.mismetas.ai.application.port.out.CoachUnavailableException;
import com.mismetas.ai.application.port.out.GoalCoachPort;
import com.mismetas.ai.domain.CoachAnswer;
import com.mismetas.ai.domain.CoachAnswer.NeedsSupport;
import com.mismetas.ai.domain.CoachAnswer.Proposals;
import com.mismetas.ai.domain.GoalSuggestion;
import com.mismetas.ai.domain.RoughGoal;
import com.mismetas.ai.domain.Wish;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.function.Supplier;
import org.junit.jupiter.api.Test;

class CoachServiceTest {

  private static final UUID ANA = UUID.randomUUID();
  private static final Wish DESEO = new Wish("Aprender inglés", null, null);
  private static final Proposals UNA =
      new Proposals(List.of(GoalSuggestion.improved("Leer 10 páginas", "Al cenar", "1 página")));

  private final Map<LocalDate, Integer> uso = new HashMap<>();
  private Instant ahora = Instant.parse("2026-12-26T03:30:00Z");
  private Supplier<CoachAnswer> ia = () -> UNA;

  private final CoachService service =
      new CoachService(new Ia(), new Uso(), persona -> ZoneId.of("America/La_Paz"), () -> ahora, 2);

  @Test
  void rf10_3_alLlegarAlLimiteNoSePreguntaALaIa() {
    assertThat(service.suggest(ANA, DESEO).remainingToday()).isEqualTo(1);
    assertThat(service.improve(ANA, new RoughGoal("Leer", null)).remainingToday()).isZero();
    ia =
        () -> {
          throw new AssertionError("No debía preguntar");
        };
    var reply = service.suggest(ANA, DESEO);
    assertThat(reply.status()).isEqualTo(Status.LIMIT);
    assertThat(reply.remainingToday()).isZero();
  }

  @Test
  void rf10_3_unaFallaNoSeDescuenta() {
    ia =
        () -> {
          throw new CoachUnavailableException();
        };
    var reply = service.suggest(ANA, DESEO);
    assertThat(reply.status()).isEqualTo(Status.UNAVAILABLE);
    assertThat(reply.suggestions()).isEmpty();
    assertThat(reply.remainingToday()).isEqualTo(2);
    assertThat(service.remainingToday(ANA)).isEqualTo(2);
  }

  @Test
  void rf10_3_unErrorInesperadoTampocoSeDescuenta() {
    ia =
        () -> {
          throw new IllegalStateException();
        };
    assertThatThrownBy(() -> service.suggest(ANA, DESEO)).isInstanceOf(IllegalStateException.class);
    assertThat(service.remainingToday(ANA)).isEqualTo(2);
  }

  @Test
  void s24_elDiaEsElDeLaPersona() {
    // En La Paz todavía es 25.
    service.suggest(ANA, DESEO);
    assertThat(uso).containsOnlyKeys(LocalDate.parse("2026-12-25"));
    ahora = Instant.parse("2026-12-26T04:00:00Z");
    assertThat(service.remainingToday(ANA)).isEqualTo(2);
  }

  @Test
  void s24_laFallaSeDevuelveAlDiaEnQueSePidio() {
    ia =
        () -> {
          ahora = Instant.parse("2026-12-26T04:00:00Z");
          throw new CoachUnavailableException();
        };
    service.suggest(ANA, DESEO);
    assertThat(uso).containsExactly(Map.entry(LocalDate.parse("2026-12-25"), 0));
  }

  @Test
  void rf09_5_unDeseoPeligrosoNoTraePropuestas() {
    ia = NeedsSupport::new;
    var reply = service.suggest(ANA, DESEO);
    assertThat(reply.status()).isEqualTo(Status.NEEDS_SUPPORT);
    assertThat(reply.suggestions()).isEmpty();
  }

  private class Ia implements GoalCoachPort {
    @Override
    public CoachAnswer suggest(Wish wish) {
      return ia.get();
    }

    @Override
    public CoachAnswer improve(RoughGoal goal) {
      return ia.get();
    }
  }

  private class Uso implements AiUsagePort {
    @Override
    public boolean take(UUID userId, LocalDate date, int limit) {
      if (used(userId, date) >= limit) {
        return false;
      }
      uso.merge(date, 1, Integer::sum);
      return true;
    }

    @Override
    public void giveBack(UUID userId, LocalDate date) {
      uso.merge(date, -1, Integer::sum);
    }

    @Override
    public int used(UUID userId, LocalDate date) {
      return uso.getOrDefault(date, 0);
    }
  }
}

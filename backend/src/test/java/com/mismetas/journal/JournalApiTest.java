package com.mismetas.journal;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;

import com.jayway.jsonpath.JsonPath;
import com.mismetas.IntegrationTest;
import java.nio.charset.StandardCharsets;
import java.time.LocalDate;
import java.time.ZoneOffset;
import java.util.Arrays;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.system.CapturedOutput;
import org.springframework.boot.test.system.OutputCaptureExtension;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.test.web.servlet.MockMvc;
import tools.jackson.databind.json.JsonMapper;

/** RF-32, RF-33 y RF-34 en la API: notas, motivos, revisión del mes, cartas y «Lo logré». */
@IntegrationTest
@ExtendWith(OutputCaptureExtension.class)
class JournalApiTest {

  private static final String DIA = "2026-01-05";
  private static final String ABRE = "2026-01-12";
  private static final String NOTA =
      """
      mutation($op: ID!, $input: DayNoteInput!) { r: saveDayNote(operationId: $op, input: $input) {
        note { localDate text mood revision } errors { code field } } }
      """;
  private static final String REVISION =
      """
      mutation($op: ID!, $input: MonthReviewInput!) { r: saveMonthReview(operationId: $op, input: $input) {
        review { month helped change revision } errors { code field } } }
      """;
  private static final String CARTA =
      """
      mutation($op: ID!, $input: WriteLetterInput!) { r: writeLetter(operationId: $op, input: $input) {
        letter { id text writtenOn openOn openedOn removed revision } errors { code field } } }
      """;
  private static final String ABRIR =
      """
      mutation($op: ID!, $id: ID!, $on: Date!) { r: openLetter(operationId: $op, id: $id, openedOn: $on) {
        letter { text openedOn removed revision } errors { code field } } }
      """;
  private static final String QUITAR =
      """
      mutation($op: ID!, $id: ID!) { r: removeLetter(operationId: $op, id: $id) {
        letter { text openedOn removed revision } errors { code field } } }
      """;
  private static final String LOGRO =
      """
      mutation($op: ID!, $input: WinInput!) { r: saveWin(operationId: $op, input: $input) {
        win { id text date removed revision } errors { code field } } }
      """;
  private static final String CREAR =
      """
      mutation($op: ID!, $input: CreateGoalInput!) { r: createGoal(operationId: $op, input: $input) {
        goal { id } errors { code field } } }
      """;
  private static final String MARCAR =
      """
      mutation($op: ID!, $input: CheckInInput!) { r: recordCheckIn(operationId: $op, input: $input) {
        checkIn { status skipped reason reasonText doneHour } errors { code field } } }
      """;
  private static final String SUMAR =
      """
      mutation($op: ID!, $input: AmountInput!) { r: addAmount(operationId: $op, input: $input) {
        checkIn { status doneHour } errors { code field } } }
      """;
  private static final String CAMBIOS =
      """
      query($since: Int!, $first: Int!) { r: changes(sinceRevision: $since, first: $first) {
        checkIns { status reason reasonText doneHour revision }
        dayNotes { localDate text mood revision }
        monthReviews { month helped change revision }
        letters { id text writtenOn openOn openedOn removed revision }
        wins { id text date removed revision } nextRevision hasMore } }
      """;

  @Autowired MockMvc mvc;
  @Autowired JsonMapper json;
  @Autowired JdbcClient jdbc;

  private String ana;

  @BeforeEach
  void preparar() throws Exception {
    ana = persona();
  }

  @Test
  void rf32_1_laNotaYElAnimoSonIndependientes() throws Exception {
    var nota = nota(ana, DIA, " Un buen día\ncon sol ", null, 0);
    assertThat(leer(nota, "note.text")).isEqualTo("Un buen día\ncon sol");
    assertThat(leer(nota, "note.mood")).isNull();
    nota(ana, "2026-01-06", "", "CALM", 0);
    var todo = cambios(ana);
    assertThat(leer(todo, "dayNotes[*].localDate")).isEqualTo(List.of(DIA, "2026-01-06"));
    assertThat(leer(todo, "dayNotes[1].text")).isEqualTo("");
    assertThat(leer(todo, "dayNotes[1].mood")).isEqualTo("CALM");
    // Una página se puede cortar entre dos notas.
    var pagina = cambios(ana, 0, 1);
    assertThat(leer(pagina, "hasMore")).isEqualTo(true);
    assertThat(leer(pagina, "dayNotes[*].localDate")).isEqualTo(List.of(DIA));
  }

  @Test
  void s110_dosTelefonosNoPierdenLaNota() throws Exception {
    int revision = (int) leer(nota(ana, DIA, "Del primero", "HAPPY", 0), "note.revision");
    var tarde = nota(ana, DIA, "Del segundo", "TIRED", 0);
    assertThat(leer(tarde, "errors[0].code")).isEqualTo("CONFLICT");
    assertThat(leer(tarde, "note.text")).isEqualTo("Del primero");
    assertThat(leer(tarde, "note.mood")).isEqualTo("HAPPY");
    assertThat(leer(cambios(ana), "dayNotes[0].text")).isEqualTo("Del primero");
    // Con la revisión actual sí cambia.
    var elegida = nota(ana, DIA, "Del segundo", "TIRED", revision);
    assertThat(leer(elegida, "errors.length()")).isEqualTo(0);
    assertThat(leer(cambios(ana), "dayNotes[0].text")).isEqualTo("Del segundo");
  }

  @Test
  void s110_laMismaNotaNoEsUnConflicto() throws Exception {
    nota(ana, DIA, "Igual", "HAPPY", 0);
    var antes = cambios(ana);
    assertThat(leer(nota(ana, DIA, "Igual", "HAPPY", 0), "errors.length()")).isEqualTo(0);
    assertThat(cambios(ana)).isEqualTo(antes);
  }

  @Test
  void rf32_3_borrarlaVaciaSuTexto() throws Exception {
    int revision = (int) leer(nota(ana, DIA, "Zanahoria", "HAPPY", 0), "note.revision");
    nota(ana, DIA, "", null, revision);
    var todo = cambios(ana);
    assertThat(todo).doesNotContain("Zanahoria");
    assertThat(leer(todo, "dayNotes.length()")).isEqualTo(1);
    assertThat(leer(todo, "dayNotes[0].mood")).isNull();
  }

  @Test
  void rf33_5_laRevisionDelMes() throws Exception {
    revision(ana, "2026-01-01", "Dormir bien", "");
    revision(ana, "2026-01-01", "Dormir bien", "Menos pantalla");
    var todo = cambios(ana);
    assertThat(leer(todo, "monthReviews.length()")).isEqualTo(1);
    assertThat(leer(todo, "monthReviews[0].helped")).isEqualTo("Dormir bien");
    assertThat(leer(todo, "monthReviews[0].change")).isEqualTo("Menos pantalla");
  }

  @Test
  void rf32_losDatosTienenLimites() throws Exception {
    var largo = "a".repeat(501);
    assertThat(leer(nota(ana, DIA, "a".repeat(500), null, 0), "errors.length()")).isEqualTo(0);
    assertThat(leer(nota(ana, DIA, largo, null, 0), "errors[0].field")).isEqualTo("text");
    var lejos = LocalDate.now(ZoneOffset.ofHours(14)).plusDays(1).toString();
    assertThat(leer(nota(ana, lejos, "a", null, 0), "errors[0].field")).isEqualTo("localDate");
    assertThat(leer(nota(ana, "1999-12-31", "a", null, 0), "errors[0].field"))
        .isEqualTo("localDate");
    assertThat(leer(revision(ana, "2026-01-01", largo, ""), "errors[0].field")).isEqualTo("helped");
    assertThat(leer(revision(ana, "2026-01-01", "", largo), "errors[0].field")).isEqualTo("change");
    assertThat(leer(revision(ana, "2026-01-02", "a", ""), "errors[0].field")).isEqualTo("month");
    assertThat(leer(revision(ana, "2090-01-01", "a", ""), "errors[0].field")).isEqualTo("month");
  }

  @Test
  void rf32_4_elMotivoAcompanaAHoyNoPuedo() throws Exception {
    var meta = meta(ana, null);
    var motivo = marcar(meta, "NONE", de("skipped", true, "reason", "TIRED"));
    assertThat(leer(motivo, "checkIn.reason")).isEqualTo("TIRED");
    var otro =
        marcar(meta, "NONE", de("skipped", true, "reason", "OTHER", "reasonText", " Visita "));
    assertThat(leer(otro, "checkIn.reasonText")).isEqualTo("Visita");
    // La app 13 repite «Hoy no puedo» sin conocer el motivo (RNF-14).
    assertThat(leer(marcar(meta, "NONE", de("skipped", true)), "checkIn.reason"))
        .isEqualTo("OTHER");
    // Deshacer lo borra.
    var deshecho = marcar(meta, "NONE", de("skipped", false));
    assertThat(leer(deshecho, "checkIn.reason")).isNull();
    assertThat(leer(deshecho, "checkIn.reasonText")).isNull();
  }

  @Test
  void rf32_4_unMotivoSinHoyNoPuedoSeRechaza() throws Exception {
    var meta = meta(ana, null);
    assertThat(leer(marcar(meta, "NONE", de("reason", "TIRED")), "errors[0].field"))
        .isEqualTo("reason");
    assertThat(leer(marcar(meta, "DONE", de("reason", "TIRED")), "errors[0].field"))
        .isEqualTo("reason");
    assertThat(
            leer(
                marcar(
                    meta, "NONE", de("skipped", true, "reason", "TIRED", "reasonText", "Visita")),
                "errors[0].field"))
        .isEqualTo("reasonText");
    assertThat(
            leer(
                marcar(
                    meta,
                    "NONE",
                    de("skipped", true, "reason", "OTHER", "reasonText", "a".repeat(121))),
                "errors[0].field"))
        .isEqualTo("reasonText");
  }

  @Test
  void rf33_2_desmarcarBorraLaHora() throws Exception {
    var meta = meta(ana, null);
    assertThat(leer(marcar(meta, "MINIMAL", de("doneHour", 7)), "checkIn.doneHour")).isEqualTo(7);
    // Cuenta la primera vez que quedó cumplida.
    assertThat(leer(marcar(meta, "DONE", de("doneHour", 21)), "checkIn.doneHour")).isEqualTo(7);
    assertThat(leer(marcar(meta, "NONE", de()), "checkIn.doneHour")).isNull();
    // Corregir otro día no lleva hora.
    assertThat(leer(marcar(meta, "DONE", de()), "checkIn.doneHour")).isNull();
    assertThat(leer(marcar(meta, "DONE", de("doneHour", 24)), "errors[0].field"))
        .isEqualTo("doneHour");
  }

  @Test
  void rf33_2_laHoraDeUnaCantidadEsLaDeCuandoSeCompleta() throws Exception {
    var meta = meta(ana, 8);
    assertThat(leer(sumar(meta, 5, 7), "checkIn.doneHour")).isNull();
    assertThat(leer(sumar(meta, 3, 12), "checkIn.doneHour")).isEqualTo(12);
    assertThat(leer(sumar(meta, 1, 20), "checkIn.doneHour")).isEqualTo(12);
    assertThat(leer(sumar(meta, -3, 21), "checkIn.doneHour")).isNull();
  }

  @Test
  void rf34_1_unaCartaSeAbreEntre7DiasY5AnosDespues() throws Exception {
    assertThat(leer(carta(nuevoId(), "a", DIA, "2026-01-11"), "errors[0].field"))
        .isEqualTo("openOn");
    assertThat(leer(carta(nuevoId(), "a", DIA, "2026-01-12"), "errors.length()")).isEqualTo(0);
    assertThat(leer(carta(nuevoId(), "a", DIA, "2031-01-05"), "errors.length()")).isEqualTo(0);
    assertThat(leer(carta(nuevoId(), "a", DIA, "2031-01-06"), "errors[0].field"))
        .isEqualTo("openOn");
    // Cinco años después de un 29 de febrero es el 28, como en la app.
    assertThat(leer(carta(nuevoId(), "a", "2024-02-29", "2029-02-28"), "errors.length()"))
        .isEqualTo(0);
    assertThat(leer(carta(nuevoId(), "a", "2024-02-29", "2029-03-01"), "errors[0].field"))
        .isEqualTo("openOn");
    var texto = "a".repeat(2000);
    assertThat(leer(carta(nuevoId(), texto, DIA, ABRE), "letter.text")).isEqualTo(texto);
    assertThat(leer(carta(nuevoId(), texto + "a", DIA, ABRE), "errors[0].field")).isEqualTo("text");
    assertThat(leer(carta(nuevoId(), " ", DIA, ABRE), "errors[0].field")).isEqualTo("text");
    var lejos = LocalDate.now(ZoneOffset.ofHours(14)).plusDays(1);
    assertThat(
            leer(
                carta(nuevoId(), "a", lejos.toString(), lejos.plusDays(30).toString()),
                "errors[0].field"))
        .isEqualTo("writtenOn");
  }

  @Test
  void rf34_2_unaCartaEscritaNoCambia() throws Exception {
    var id = nuevoId();
    carta(id, "La primera", DIA, ABRE);
    var otra = carta(id, "Otra", DIA, ABRE);
    assertThat(leer(otra, "errors[0].code")).isEqualTo("CONFLICT");
    assertThat(leer(otra, "letter.text")).isEqualTo("La primera");
    assertThat(leer(cambios(ana), "letters[*].text")).isEqualTo(List.of("La primera"));
  }

  @Test
  void rf34_2_noSeAbreAntesDeTiempo() throws Exception {
    var id = nuevoId();
    carta(id, "Hola", DIA, ABRE);
    assertThat(leer(abrir(ana, id, "2026-01-11"), "errors[0].field")).isEqualTo("openedOn");
    // Tampoco diciendo que ya es el día: todavía no lo es en ningún lugar.
    var hoy = LocalDate.now(ZoneOffset.ofHours(14));
    var futura = nuevoId();
    carta(futura, "Hola", hoy.toString(), hoy.plusDays(7).toString());
    assertThat(leer(abrir(ana, futura, hoy.plusDays(7).toString()), "errors[0].field"))
        .isEqualTo("openedOn");
    assertThat(leer(cambios(ana), "letters[*].openedOn")).isEqualTo(Arrays.asList(null, null));
  }

  @Test
  void rf34_3_abiertaEnDosTelefonosQuedaLaPrimera() throws Exception {
    var id = nuevoId();
    carta(id, "Hola", DIA, ABRE);
    assertThat(leer(abrir(ana, id, ABRE), "letter.openedOn")).isEqualTo(ABRE);
    var antes = cambios(ana);
    var despues = abrir(ana, id, "2026-01-20");
    assertThat(leer(despues, "errors.length()")).isEqualTo(0);
    assertThat(leer(despues, "letter.openedOn")).isEqualTo(ABRE);
    assertThat(cambios(ana)).isEqualTo(antes);
  }

  @Test
  void rf34_2_quitarlaVaciaSuTextoYNoTieneVueltaAtras() throws Exception {
    var id = nuevoId();
    carta(id, "Zanahoria", DIA, ABRE);
    assertThat(leer(quitar(ana, id), "letter.removed")).isEqualTo(true);
    var antes = cambios(ana);
    assertThat(antes).doesNotContain("Zanahoria");
    assertThat(leer(antes, "letters[0].removed")).isEqualTo(true);
    // Otro teléfono que aún no lo sabía.
    assertThat(leer(quitar(ana, id), "errors.length()")).isEqualTo(0);
    assertThat(leer(abrir(ana, id, ABRE), "letter.removed")).isEqualTo(true);
    assertThat(leer(carta(id, "Otra vez", DIA, ABRE), "errors[0].code")).isEqualTo("CONFLICT");
    assertThat(cambios(ana)).isEqualTo(antes);
  }

  @Test
  void rf34_4_loLogreSeAgregaSeCambiaYSeQuita() throws Exception {
    var id = nuevoId();
    logro(ana, id, " Aprobé ", "1995-06-01", false);
    assertThat(leer(cambios(ana), "wins[0].text")).isEqualTo("Aprobé");
    logro(ana, id, "Aprobé el examen", "2026-01-05", false);
    assertThat(leer(cambios(ana), "wins[*].text")).isEqualTo(List.of("Aprobé el examen"));
    logro(ana, id, "Aprobé el examen", "2026-01-05", true);
    assertThat(leer(cambios(ana), "wins[0].removed")).isEqualTo(true);
    assertThat(leer(cambios(ana), "wins[0].text")).isEqualTo("");
    var lejos = LocalDate.now(ZoneOffset.ofHours(14)).plusDays(1).toString();
    assertThat(leer(logro(ana, nuevoId(), "a", lejos, false), "errors[0].field")).isEqualTo("date");
    assertThat(leer(logro(ana, nuevoId(), "", DIA, false), "errors[0].field")).isEqualTo("text");
    assertThat(leer(logro(ana, nuevoId(), "a".repeat(201), DIA, false), "errors[0].field"))
        .isEqualTo("text");
    assertThat(leer(logro(ana, nuevoId(), "a".repeat(200), DIA, false), "errors.length()"))
        .isEqualTo(0);
  }

  @Test
  void rf12_1_repetirAbrirOQuitarNoRepiteElCambio() throws Exception {
    var id = nuevoId();
    carta(id, "Hola", DIA, ABRE);
    for (var consulta : List.of(ABRIR, QUITAR)) {
      var variables = de("op", nuevoId(), "id", id);
      if (consulta.equals(ABRIR)) {
        variables.put("on", ABRE);
      }
      var primera = graphql(ana, consulta, variables);
      var antes = cambios(ana);
      assertThat(graphql(ana, consulta, variables)).isEqualTo(primera);
      assertThat(cambios(ana)).isEqualTo(antes);
    }
  }

  @Test
  void rf01_laCartaDeOtraPersonaNoExiste() throws Exception {
    var luis = persona();
    var id = nuevoId();
    carta(id, "De Ana", DIA, ABRE);
    for (var respuesta :
        List.of(
            abrir(luis, id, ABRE),
            quitar(luis, id),
            abrir(luis, nuevoId(), ABRE),
            quitar(luis, nuevoId()))) {
      assertThat(leer(respuesta, "errors[0].code")).isEqualTo("NOT_FOUND");
      assertThat(leer(respuesta, "letter")).isNull();
    }
    logro(luis, id, "De Luis", DIA, false);
    assertThat(leer(cambios(ana), "letters[*].text")).isEqualTo(List.of("De Ana"));
    assertThat(leer(cambios(ana), "wins.length()")).isEqualTo(0);
  }

  @Test
  void rnf14_loQueDejaLaImagenAnteriorSeIgnora() throws Exception {
    var meta = meta(ana, null);
    marcar(meta, "DONE", de("doneHour", 7));
    jdbc.sql("update check_ins set status = 'NONE', reason = 'TIRED' where goal_id = ?::uuid")
        .param(meta)
        .update();
    var todo = cambios(ana);
    assertThat(leer(todo, "checkIns[0].doneHour")).isNull();
    assertThat(leer(todo, "checkIns[0].reason")).isNull();
  }

  @Test
  void rf12_1_repetirLaOperacionNoRepiteElCambio() throws Exception {
    var casos =
        Map.of(
            NOTA, de("localDate", DIA, "text", "a", "mood", null, "baseRevision", 0),
            REVISION, de("month", "2026-01-01", "helped", "a", "change", ""),
            CARTA, de("id", nuevoId(), "text", "a", "writtenOn", DIA, "openOn", ABRE),
            LOGRO, de("id", nuevoId(), "text", "a", "date", DIA));
    for (var caso : casos.entrySet()) {
      var operacion = nuevoId();
      var primera = operar(ana, caso.getKey(), operacion, caso.getValue());
      assertThat(leer(primera, "errors.length()")).isEqualTo(0);
      var antes = cambios(ana);
      assertThat(operar(ana, caso.getKey(), operacion, caso.getValue())).isEqualTo(primera);
      assertThat(cambios(ana)).isEqualTo(antes);
      var otra = new HashMap<>(caso.getValue());
      otra.computeIfPresent("localDate", (campo, fecha) -> "2026-01-06");
      otra.computeIfPresent("month", (campo, fecha) -> "2025-12-01");
      otra.computeIfPresent("id", (campo, id) -> nuevoId());
      assertThat(leer(operar(ana, caso.getKey(), operacion, otra), "errors[0].field"))
          .isEqualTo("operationId");
    }
  }

  @Test
  void rf01_cadaPersonaVeLoSuyo() throws Exception {
    var luis = persona();
    nota(ana, DIA, "De Ana", null, 0);
    // No hay conflicto con la nota de otra persona.
    assertThat(leer(nota(luis, DIA, "De Luis", null, 0), "errors.length()")).isEqualTo(0);
    revision(luis, "2026-01-01", "De Luis", "");
    assertThat(leer(cambios(ana), "dayNotes[*].text")).isEqualTo(List.of("De Ana"));
    assertThat(leer(cambios(ana), "monthReviews.length()")).isEqualTo(0);
  }

  @Test
  void rnf15_losTextosNoAparecenEnLosRegistros(CapturedOutput salida) throws Exception {
    var meta = meta(ana, null);
    for (var texto : List.of("Zanahoria", "Zanahoria".repeat(300))) {
      var id = nuevoId();
      carta(id, texto, DIA, ABRE);
      carta(id, texto, DIA, ABRE);
      abrir(ana, id, ABRE);
      quitar(ana, id);
      logro(ana, nuevoId(), texto, DIA, false);
      nota(ana, DIA, texto, "TOUGH", 0);
      revision(ana, "2026-01-01", texto, texto);
      marcar(meta, "NONE", de("skipped", true, "reason", "OTHER", "reasonText", texto));
    }
    assertThat(salida.getAll()).doesNotContain("Zanahoria").doesNotContain("TOUGH");
  }

  @Test
  void rf01_6_borrarLaCuentaBorraTodo() throws Exception {
    var clave = "Zanahoria " + nuevoId();
    nota(ana, DIA, clave, null, 0);
    revision(ana, "2026-01-01", clave, "");
    carta(nuevoId(), clave, DIA, ABRE);
    logro(ana, nuevoId(), clave, DIA, false);
    graphql(
        ana,
        "mutation($p: String!) { r: deleteAccount(password: $p) }",
        Map.of("p", "una clave larga"));
    var quedan =
        jdbc.sql(
                """
                select (select count(*) from day_notes where text = :clave)
                  + (select count(*) from month_reviews where helped = :clave)
                  + (select count(*) from letters where text = :clave)
                  + (select count(*) from wins where text = :clave)
                """)
            .param("clave", clave);
    assertThat(quedan.query(Integer.class).single()).isZero();
  }

  private String nota(String token, String dia, String texto, String animo, int revision)
      throws Exception {
    return operar(
        token, NOTA, de("localDate", dia, "text", texto, "mood", animo, "baseRevision", revision));
  }

  private String revision(String token, String mes, String ayudo, String cambiar) throws Exception {
    return operar(token, REVISION, de("month", mes, "helped", ayudo, "change", cambiar));
  }

  private String carta(String id, String texto, String escrita, String abre) throws Exception {
    return operar(ana, CARTA, de("id", id, "text", texto, "writtenOn", escrita, "openOn", abre));
  }

  private String abrir(String token, String id, String dia) throws Exception {
    return graphql(token, ABRIR, Map.of("op", nuevoId(), "id", id, "on", dia));
  }

  private String quitar(String token, String id) throws Exception {
    return graphql(token, QUITAR, Map.of("op", nuevoId(), "id", id));
  }

  private String logro(String token, String id, String texto, String dia, boolean quitado)
      throws Exception {
    return operar(token, LOGRO, de("id", id, "text", texto, "date", dia, "removed", quitado));
  }

  private String meta(String token, Integer cantidad) throws Exception {
    var id = nuevoId();
    var entrada = de("id", id, "text", "Leer", "days", List.of("MON"), "effectiveFrom", DIA);
    entrada.put("dayPart", "ANYTIME");
    if (cantidad != null) {
      entrada.put("target", cantidad);
      entrada.put("unit", "vasos");
    }
    assertThat(leer(operar(token, CREAR, entrada), "errors.length()")).isEqualTo(0);
    return id;
  }

  private String marcar(String meta, String estado, Map<String, Object> mas) throws Exception {
    var entrada = de("id", nuevoId(), "goalId", meta, "localDate", DIA, "status", estado);
    entrada.putAll(mas);
    return operar(ana, MARCAR, entrada);
  }

  private String sumar(String meta, int cuanto, int hora) throws Exception {
    var entrada = de("id", nuevoId(), "goalId", meta, "localDate", DIA, "delta", cuanto);
    entrada.put("doneHour", hora);
    return operar(ana, SUMAR, entrada);
  }

  private static String nuevoId() {
    return UUID.randomUUID().toString();
  }

  /** Como {@code Map.of}, pero se puede cambiar y admite nulos. */
  private static Map<String, Object> de(Object... pares) {
    var mapa = new HashMap<String, Object>();
    for (int i = 0; i < pares.length; i += 2) {
      mapa.put((String) pares[i], pares[i + 1]);
    }
    return mapa;
  }

  private String operar(String token, String consulta, Map<String, Object> entrada)
      throws Exception {
    return operar(token, consulta, nuevoId(), entrada);
  }

  private String operar(
      String token, String consulta, String operacion, Map<String, Object> entrada)
      throws Exception {
    return graphql(token, consulta, Map.of("op", operacion, "input", entrada));
  }

  private String cambios(String token) throws Exception {
    return cambios(token, 0, 200);
  }

  private String cambios(String token, int desde, int cuantos) throws Exception {
    return graphql(token, CAMBIOS, Map.of("since", desde, "first", cuantos));
  }

  private String persona() throws Exception {
    var cuerpo =
        Map.of(
            "email", "p" + UUID.randomUUID() + "@ejemplo.com",
            "password", "una clave larga",
            "timeZone", "UTC");
    return JsonPath.read(enviar("/auth/register", null, cuerpo), "$.accessToken");
  }

  private String graphql(String token, String consulta, Map<String, Object> variables)
      throws Exception {
    return enviar("/graphql", token, Map.of("query", consulta, "variables", variables));
  }

  private String enviar(String ruta, String token, Map<String, ?> cuerpo) throws Exception {
    var peticion =
        post(ruta)
            .contentType(MediaType.APPLICATION_JSON)
            .content(json.writeValueAsString(cuerpo))
            .with(solicitud -> {
              solicitud.setRemoteAddr("10.9.0.5");
              return solicitud;
            });
    if (token != null) {
      peticion.header("Authorization", "Bearer " + token);
    }
    return mvc.perform(peticion)
        .andReturn()
        .getResponse()
        .getContentAsString(StandardCharsets.UTF_8);
  }

  private static Object leer(String respuesta, String ruta) {
    return JsonPath.read(respuesta, "$.data.r." + ruta);
  }
}

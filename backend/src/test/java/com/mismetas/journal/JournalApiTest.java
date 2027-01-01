package com.mismetas.journal;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;

import com.jayway.jsonpath.JsonPath;
import com.mismetas.IntegrationTest;
import java.nio.charset.StandardCharsets;
import java.time.LocalDate;
import java.time.ZoneOffset;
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

/** RF-32 y RF-33 en la API: nota del día, ánimo, motivo, hora y revisión del mes. */
@IntegrationTest
@ExtendWith(OutputCaptureExtension.class)
class JournalApiTest {

  private static final String DIA = "2026-01-05";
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
        monthReviews { month helped change revision } nextRevision hasMore } }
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
            REVISION, de("month", "2026-01-01", "helped", "a", "change", ""));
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
    for (var texto : List.of("Zanahoria", "Zanahoria".repeat(100))) {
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
    graphql(
        ana,
        "mutation($p: String!) { r: deleteAccount(password: $p) }",
        Map.of("p", "una clave larga"));
    var quedan =
        jdbc.sql(
                """
                select (select count(*) from day_notes where text = :clave)
                  + (select count(*) from month_reviews where helped = :clave)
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

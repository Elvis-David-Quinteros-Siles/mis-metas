import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;
import java.util.UUID;
import java.util.concurrent.Callable;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.ConcurrentLinkedQueue;
import java.util.concurrent.Executors;
import java.util.concurrent.Semaphore;
import java.util.concurrent.ThreadLocalRandom;
import java.util.regex.Pattern;

/**
 * RNF-02: 50 personas a la vez, cada una con 8 metas, sin pausas entre peticiones.
 *
 * <p>{@code java Carga.java <dirección> <preparar|medir>}. Lo ejecuta {@code medir.sh}.
 */
public class Carga {
  static final int PERSONAS = 50;
  static final int METAS = 8;
  static final long LIMITE_MS = 300;
  static final Duration CALENTAR = Duration.ofSeconds(10);
  static final Duration MEDIR = Duration.ofSeconds(30);

  // Las mismas consultas que la app (sync_api.dart), con los datos como variables.
  static final String META =
      "id text dayPart cue why minimalVersion photoId schedules { effectiveFrom days } createdOn deletedAt revision";
  static final String REGISTRO = "id goalId localDate status revision";
  static final String CREAR =
      "mutation($operationId: ID!, $input: CreateGoalInput!) { createGoal(operationId: $operationId, input: $input) { goal { "
          + META
          + " } errors { code } } }";
  static final String MARCAR =
      "mutation($operationId: ID!, $input: CheckInInput!) { recordCheckIn(operationId: $operationId, input: $input) { checkIn { "
          + REGISTRO
          + " } errors { code } } }";
  static final String CAMBIOS =
      "query($since: Int!) { changes(sinceRevision: $since) { goals { "
          + META
          + " } checkIns { "
          + REGISTRO
          + " } reminders { morningTime morningEnabled eveningTime eveningEnabled revision } purgedGoalIds nextRevision hasMore } }";

  static final HttpClient http =
      HttpClient.newBuilder().version(HttpClient.Version.HTTP_1_1).build();
  static final Map<String, ConcurrentLinkedQueue<Long>> tiempos = new ConcurrentHashMap<>();
  static String servidor;

  record Persona(String token, List<String> metas) {}

  public static void main(String[] args) throws Exception {
    servidor = args[0];
    if (args[1].equals("preparar")) {
      // De 5 en 5: cifrar 50 contraseñas a la vez no es lo que se mide.
      var turnos = new Semaphore(5);
      aLaVez(i -> porTurnos(turnos, () -> crear(i)));
      return;
    }
    var turnos = new Semaphore(5);
    var personas = aLaVez(i -> porTurnos(turnos, () -> entrar(i)));
    usar(personas, CALENTAR);
    tiempos.clear();
    usar(personas, MEDIR);
    System.exit(resumir() ? 0 : 1);
  }

  interface Paso<T> {
    T hacer(int persona) throws Exception;
  }

  static <T> List<T> aLaVez(Paso<T> paso) throws Exception {
    try (var hilos = Executors.newVirtualThreadPerTaskExecutor()) {
      var tareas = new ArrayList<Callable<T>>();
      for (var i = 0; i < PERSONAS; i++) {
        var persona = i;
        tareas.add(() -> paso.hacer(persona));
      }
      var resultados = new ArrayList<T>();
      for (var futuro : hilos.invokeAll(tareas)) resultados.add(futuro.get());
      return resultados;
    }
  }

  static <T> T porTurnos(Semaphore turnos, Callable<T> paso) throws Exception {
    turnos.acquire();
    try {
      return paso.call();
    } finally {
      turnos.release();
    }
  }

  static Void crear(int i) throws Exception {
    var token =
        token(
            "/auth/register",
            "{\"email\":\"carga%d@example.com\",\"password\":\"clave-de-carga\",\"timeZone\":\"America/La_Paz\"}"
                .formatted(i));
    for (var m = 0; m < METAS; m++) {
      graphql(
          token,
          CREAR,
          "{\"operationId\":\"%s\",\"input\":{\"id\":\"%s\",\"text\":\"Meta %d\",\"days\":[\"MON\",\"TUE\",\"WED\",\"THU\",\"FRI\",\"SAT\",\"SUN\"],\"effectiveFrom\":\"%s\"}}"
              .formatted(id(), id(), m, LocalDate.now().minusYears(1)));
    }
    return null;
  }

  static Persona entrar(int i) throws Exception {
    var token =
        token(
            "/auth/login",
            "{\"email\":\"carga%d@example.com\",\"password\":\"clave-de-carga\"}".formatted(i));
    var metas = new ArrayList<String>();
    var ids =
        Pattern.compile("\"id\":\"([^\"]+)\"")
            .matcher(graphql(token, "{ changes(sinceRevision: 0) { goals { id } } }", "{}"));
    while (ids.find()) metas.add(ids.group(1));
    if (metas.size() != METAS) throw new IllegalStateException("Metas: " + metas.size());
    return new Persona(token, metas);
  }

  /** Lo que hace la app: marcar, buscar cambios y, a veces, bajar todo en un teléfono nuevo. */
  static void usar(List<Persona> personas, Duration tiempo) throws Exception {
    var fin = System.nanoTime() + tiempo.toNanos();
    aLaVez(
        i -> {
          var persona = personas.get(i);
          var azar = ThreadLocalRandom.current();
          while (System.nanoTime() < fin) {
            var dado = azar.nextInt(100);
            if (dado < 40) {
              medir(
                  "marcar una meta",
                  persona.token,
                  MARCAR,
                  "{\"operationId\":\"%s\",\"input\":{\"id\":\"%s\",\"goalId\":\"%s\",\"localDate\":\"%s\",\"status\":\"DONE\"}}"
                      .formatted(
                          id(),
                          id(),
                          persona.metas.get(azar.nextInt(METAS)),
                          LocalDate.now().minusDays(azar.nextInt(7))));
            } else if (dado < 90) {
              medir("buscar cambios", persona.token, CAMBIOS, desde(1_000_000));
            } else {
              medir("bajar una página", persona.token, CAMBIOS, desde(azar.nextInt(2000)));
            }
          }
          return null;
        });
  }

  static String desde(int revision) {
    return "{\"since\":%d}".formatted(revision);
  }

  static void medir(String nombre, String token, String consulta, String variables) throws Exception {
    var inicio = System.nanoTime();
    graphql(token, consulta, variables);
    tiempos
        .computeIfAbsent(nombre, n -> new ConcurrentLinkedQueue<>())
        .add(System.nanoTime() - inicio);
  }

  static boolean resumir() {
    var bien = true;
    var total = 0;
    System.out.println("| Consulta | Peticiones | Mediana | Percentil 95 |");
    System.out.println("| --- | --- | --- | --- |");
    for (var grupo : new TreeMap<>(tiempos).entrySet()) {
      var orden = grupo.getValue().stream().mapToLong(t -> t).sorted().toArray();
      var p95 = ms(orden, 0.95);
      System.out.printf(
          "| %s | %d | %.0f ms | %.0f ms |%n",
          grupo.getKey(), orden.length, ms(orden, 0.5), p95);
      bien &= p95 < LIMITE_MS;
      total += orden.length;
    }
    System.out.printf(
        "%n%d peticiones por segundo. %s%n",
        total / MEDIR.toSeconds(), bien ? "Cumple RNF-02." : "No cumple RNF-02.");
    return bien;
  }

  static double ms(long[] orden, double parte) {
    return orden[(int) Math.min(orden.length - 1, orden.length * parte)] / 1e6;
  }

  static String token(String ruta, String cuerpo) throws Exception {
    var texto = pedir(HttpRequest.newBuilder(URI.create(servidor + ruta)), cuerpo);
    var token = Pattern.compile("\"accessToken\":\"([^\"]+)\"").matcher(texto);
    if (!token.find()) throw new IllegalStateException("Sin token");
    return token.group(1);
  }

  static String graphql(String token, String consulta, String variables) throws Exception {
    var texto =
        pedir(
            HttpRequest.newBuilder(URI.create(servidor + "/graphql"))
                .header("Authorization", "Bearer " + token),
            "{\"query\":\"" + consulta + "\",\"variables\":" + variables + "}");
    // GraphQL responde 200 aunque falle: un error rápido no puede contar como bueno.
    if (texto.contains("\"code\"") || texto.contains("\"message\"")) {
      throw new IllegalStateException(texto);
    }
    return texto;
  }

  static String pedir(HttpRequest.Builder peticion, String cuerpo) throws Exception {
    var respuesta =
        http.send(
            peticion
                .header("Content-Type", "application/json")
                .POST(HttpRequest.BodyPublishers.ofString(cuerpo))
                .build(),
            HttpResponse.BodyHandlers.ofString());
    if (respuesta.statusCode() / 100 != 2) {
      throw new IllegalStateException(respuesta.statusCode() + " " + respuesta.body());
    }
    return respuesta.body();
  }

  static String id() {
    return UUID.randomUUID().toString();
  }
}

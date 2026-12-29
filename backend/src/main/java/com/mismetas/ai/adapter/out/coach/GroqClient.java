package com.mismetas.ai.adapter.out.coach;

import com.mismetas.ai.application.port.out.CoachUnavailableException;
import com.mismetas.goal.domain.InvalidGoalException;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpRequest.BodyPublishers;
import java.net.http.HttpResponse.BodyHandlers;
import java.time.Duration;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ExecutionException;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.TimeoutException;
import java.util.function.Function;
import java.util.function.Supplier;
import java.util.stream.Stream;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import tools.jackson.core.JacksonException;
import tools.jackson.databind.json.JsonMapper;

/** Habla con la API de Groq. En los registros solo queda el tipo de fallo. */
class GroqClient {

  static final Map<String, Object> TEXT = Map.of("type", "string");
  static final Map<String, Object> FLAG = Map.of("type", "boolean");
  static final Map<String, Object> NUMBER = Map.of("type", "integer");

  private static final Logger log = LoggerFactory.getLogger(GroqClient.class);
  private static final int ATTEMPTS = 2;

  /** Alcanza de sobra: también incluye lo que el modelo piensa antes de responder. */
  private static final int MAX_TOKENS = 2000;

  private final JsonMapper json = new JsonMapper();
  private final HttpClient client = HttpClient.newHttpClient();
  private final URI url;
  private final String apiKey;
  private final String model;
  private final Duration timeout;

  GroqClient(CoachProperties properties) {
    if (properties.apiKey() == null || properties.apiKey().isBlank()) {
      throw new IllegalStateException("Falta MISMETAS_AI_API_KEY");
    }
    apiKey = properties.apiKey();
    url = properties.url().resolve("/openai/v1/chat/completions");
    model = properties.model();
    timeout = properties.timeout();
  }

  /**
   * Solo devuelve una respuesta completa y válida; si no, {@link CoachUnavailableException}.
   *
   * @param data lo que escribió la persona: va aparte de las instrucciones
   * @param refused qué responder si el modelo se niega
   */
  <T, R> R ask(
      String instructions,
      Object data,
      Map<String, Object> schema,
      Class<T> shape,
      Function<T, R> toDomain,
      Supplier<R> refused) {
    var deadline = System.nanoTime() + timeout.toNanos();
    var request = request(instructions, data, schema);
    for (var attempt = 0; attempt < ATTEMPTS; attempt++) {
      var body = send(request, deadline - System.nanoTime());
      try {
        var choice = json.readTree(body).path("choices").path(0);
        var message = choice.path("message");
        if (!message.path("refusal").asString("").isBlank()) {
          return refused.get();
        }
        if (choice.path("finish_reason").asString("").equals("stop")) {
          return toDomain.apply(json.readValue(message.path("content").asString(""), shape));
        }
        log.warn("Respuesta de la IA sin terminar");
      } catch (JacksonException | InvalidGoalException _) {
        log.warn("Respuesta de la IA no válida");
      }
    }
    throw new CoachUnavailableException();
  }

  private HttpRequest request(String instructions, Object data, Map<String, Object> schema) {
    var body =
        Map.of(
            "model",
            model,
            "max_completion_tokens",
            MAX_TOKENS,
            // Una tarea corta: importa más responder a tiempo.
            "reasoning_effort",
            "low",
            "include_reasoning",
            false,
            "messages",
            List.of(
                Map.of("role", "system", "content", instructions),
                Map.of("role", "user", "content", json.writeValueAsString(data))),
            "response_format",
            Map.of(
                "type",
                "json_schema",
                "json_schema",
                Map.of("name", "respuesta", "strict", true, "schema", schema)));
    return HttpRequest.newBuilder(url)
        .header("Authorization", "Bearer " + apiKey)
        .header("Content-Type", "application/json")
        .POST(BodyPublishers.ofString(json.writeValueAsString(body)))
        .build();
  }

  /** Espera la respuesta completa: el límite propio de HttpClient no incluye el cuerpo. */
  private String send(HttpRequest request, long nanos) {
    var pending = client.sendAsync(request, BodyHandlers.ofString());
    try {
      var response = pending.get(nanos, TimeUnit.NANOSECONDS);
      if (response.statusCode() == 200) {
        return response.body();
      }
      log.warn("IA no disponible: {}", response.statusCode());
    } catch (TimeoutException | ExecutionException e) {
      log.warn("IA no disponible: {}", e.getClass().getSimpleName());
    } catch (InterruptedException _) {
      Thread.currentThread().interrupt();
    } finally {
      pending.cancel(true);
    }
    throw new CoachUnavailableException();
  }

  /** Groq exige que todo sea obligatorio y que no se admita nada más. */
  static Map<String, Object> object(Map<String, Object> properties) {
    return Map.of(
        "type",
        "object",
        "properties",
        properties,
        "required",
        List.copyOf(properties.keySet()),
        "additionalProperties",
        false);
  }

  static Map<String, Object> array(Map<String, Object> items) {
    return Map.of("type", "array", "items", items);
  }

  static Map<String, Object> oneOf(Enum<?>[] values) {
    return Map.of("type", "string", "enum", Stream.of(values).map(Enum::name).toList());
  }
}

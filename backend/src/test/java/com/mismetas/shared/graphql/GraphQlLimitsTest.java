package com.mismetas.shared.graphql;

import static org.assertj.core.api.Assertions.assertThat;

import graphql.ExecutionResult;
import graphql.GraphQL;
import graphql.execution.instrumentation.ChainedInstrumentation;
import graphql.schema.idl.RuntimeWiring;
import graphql.schema.idl.SchemaGenerator;
import graphql.schema.idl.SchemaParser;
import java.util.List;
import org.junit.jupiter.api.Test;

class GraphQlLimitsTest {

  private final GraphQL graphql =
      GraphQL.newGraphQL(
              new SchemaGenerator()
                  .makeExecutableSchema(
                      new SchemaParser().parse("type Query { hijo: Query nombre: String }"),
                      RuntimeWiring.MOCKED_WIRING))
          .instrumentation(
              new ChainedInstrumentation(
                  List.of(
                      new GraphQlConfiguration().maxDepth(),
                      new GraphQlConfiguration().maxComplexity())))
          .build();

  @Test
  void rnf02_laProfundidadMaximaEs8() {
    assertThat(anidada(8).getErrors()).isEmpty();
    assertThat(anidada(9).getErrors()).isNotEmpty();
  }

  @Test
  void rnf02_laComplejidadTieneLimite() {
    assertThat(alias(200).getErrors()).isEmpty();
    assertThat(alias(201).getErrors()).isNotEmpty();
  }

  private ExecutionResult anidada(int niveles) {
    return graphql.execute(
        "{ " + "hijo { ".repeat(niveles - 1) + "nombre" + " }".repeat(niveles - 1) + " }");
  }

  private ExecutionResult alias(int campos) {
    var consulta = new StringBuilder("{");
    for (int i = 0; i < campos; i++) {
      consulta.append(" a").append(i).append(": nombre");
    }
    return graphql.execute(consulta.append(" }").toString());
  }
}

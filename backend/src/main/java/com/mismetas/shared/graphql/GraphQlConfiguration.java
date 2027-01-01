package com.mismetas.shared.graphql;

import graphql.analysis.MaxQueryComplexityInstrumentation;
import graphql.analysis.MaxQueryDepthInstrumentation;
import graphql.scalars.ExtendedScalars;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.graphql.execution.RuntimeWiringConfigurer;

@Configuration(proxyBeanMethods = false)
class GraphQlConfiguration {

  private static final int MAX_DEPTH = 8;

  /** La consulta más grande de la app, la de cambios, ronda los 110 campos. */
  private static final int MAX_COMPLEXITY = 200;

  @Bean
  MaxQueryDepthInstrumentation maxDepth() {
    return new MaxQueryDepthInstrumentation(MAX_DEPTH);
  }

  @Bean
  MaxQueryComplexityInstrumentation maxComplexity() {
    return new MaxQueryComplexityInstrumentation(MAX_COMPLEXITY);
  }

  @Bean
  RuntimeWiringConfigurer scalars() {
    return wiring ->
        wiring
            .scalar(ExtendedScalars.Date)
            .scalar(ExtendedScalars.DateTime)
            .scalar(ExtendedScalars.LocalTime);
  }
}

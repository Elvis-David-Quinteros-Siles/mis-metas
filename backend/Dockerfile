FROM eclipse-temurin:25-jdk AS construccion
WORKDIR /src
COPY gradlew settings.gradle.kts build.gradle.kts ./
COPY gradle gradle
RUN ./gradlew --version
COPY src src
RUN ./gradlew bootJar --no-daemon --console=plain && cp build/libs/*.jar /app.jar

FROM eclipse-temurin:25-jre
RUN useradd --system --no-create-home mismetas
USER mismetas
COPY --from=construccion /app.jar /app.jar
EXPOSE 8080
ENTRYPOINT ["java", "-jar", "/app.jar"]

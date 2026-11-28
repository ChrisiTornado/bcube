# syntax=docker/dockerfile:1
# Build context is bcube-services/ (the parent POM lives there): see the root docker-compose.yml.
FROM eclipse-temurin:25-jdk AS build
WORKDIR /app
COPY .mvn .mvn
COPY mvnw pom.xml ./
COPY access-service/pom.xml access-service/
COPY api-gateway/pom.xml api-gateway/
COPY booking-service/pom.xml booking-service/
COPY payment-service/pom.xml payment-service/
COPY studio-service/pom.xml studio-service/
COPY user-service/pom.xml user-service/
COPY payment-service/src payment-service/src
RUN --mount=type=cache,target=/root/.m2 ./mvnw -B -pl payment-service -am clean package -DskipTests

FROM eclipse-temurin:25-jre
RUN useradd --system --create-home --shell /usr/sbin/nologin appuser
WORKDIR /app
COPY --from=build /app/payment-service/target/*.jar app.jar
USER appuser

# Size the heap from the container memory limit (default is only 25%).
ENV JAVA_TOOL_OPTIONS="-XX:MaxRAMPercentage=75"

EXPOSE 8085
ENTRYPOINT ["java", "-jar", "app.jar"]

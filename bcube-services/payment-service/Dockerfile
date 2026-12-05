# syntax=docker/dockerfile:1
# Build context is bcube-services/ (the multi-module Maven project), not this folder:
#   docker build -f payment-service/Dockerfile bcube-services
# Build stage
FROM eclipse-temurin:25-jdk AS build
WORKDIR /app
COPY . .
RUN --mount=type=cache,target=/root/.m2 ./mvnw -B -pl payment-service -am clean package -DskipTests

# Runtime stage
FROM eclipse-temurin:25-jre
# Fixed numeric UID: Kubernetes (runAsNonRoot) can only verify a numeric user is not root.
RUN useradd --system --uid 10001 --create-home --shell /usr/sbin/nologin appuser
WORKDIR /app
COPY --from=build /app/payment-service/target/payment-service-*.jar app.jar
USER 10001

# Size the heap from the container memory limit (default is only 25%).
ENV JAVA_TOOL_OPTIONS="-XX:MaxRAMPercentage=75"

EXPOSE 8085
ENTRYPOINT ["java", "-jar", "app.jar"]

# Stage 1: Build JAR with Maven & JDK 17
FROM maven:3.9.9-eclipse-temurin-17 AS builder
WORKDIR /app
COPY pom.xml .
RUN mvn -B -q dependency:go-offline
COPY src ./src
RUN mvn -B clean package -DskipTests

# Stage 2: Minimal non-root JRE runtime
FROM eclipse-temurin:17-jre-alpine
LABEL maintainer="srinutechguru@gmail.com"
LABEL org.opencontainers.image.source="https://github.com/srinutechguru/cap08-corporate-cicd-springboot-pipeline"

RUN addgroup -S stggroup && adduser -S stguser -G stggroup
WORKDIR /app
COPY --from=builder /app/target/*.jar app.jar
RUN chown -R stguser:stggroup /app

USER stguser
EXPOSE 8080

HEALTHCHECK --interval=15s --timeout=3s --start-period=15s --retries=3 \
  CMD wget -qO- http://localhost:8080/actuator/health || exit 1

ENTRYPOINT ["java", "-XX:+UseContainerSupport", "-XX:MaxRAMPercentage=75.0", "-jar", "app.jar"]

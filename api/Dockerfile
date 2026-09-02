# ---- Build ----
FROM eclipse-temurin:21-jdk AS build
WORKDIR /build

# Copia primeiro só o necessário para resolver dependências, para cachear essa
# camada entre builds enquanto o código-fonte muda mas o pom.xml não.
COPY .mvn/ .mvn/
COPY mvnw pom.xml ./
RUN ./mvnw -B dependency:go-offline

COPY src ./src
RUN ./mvnw -B clean package -DskipTests

# ---- Runtime ----
FROM eclipse-temurin:21-jre
WORKDIR /app

RUN useradd --system --create-home --shell /usr/sbin/nologin appuser
COPY --from=build /build/target/*.jar app.jar
USER appuser

EXPOSE 8080
ENTRYPOINT ["java", "-jar", "/app/app.jar"]

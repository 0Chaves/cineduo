# ---- Build ----
FROM eclipse-temurin:21-jdk AS build
WORKDIR /build

# Copia primeiro só o necessário para resolver dependências, para cachear essa
# camada entre builds enquanto o código-fonte muda mas o pom.xml não.
COPY .mvn/ .mvn/
COPY mvnw pom.xml ./
# O bit de execução do mvnw às vezes não sobrevive ao checkout no Windows;
# garante aqui independente do que o git trouxe.
RUN chmod +x mvnw && ./mvnw -B dependency:go-offline

COPY src ./src
RUN ./mvnw -B clean package -DskipTests

# ---- Runtime ----
FROM eclipse-temurin:21-jre
WORKDIR /app

# curl só para o HEALTHCHECK do docker-compose (a imagem base não vem com
# nenhum cliente HTTP) - é assim que o Caddy sabe esperar a aplicação
# terminar de subir antes de mandar tráfego pra cá (ver docker-compose.yml).
RUN apt-get update && apt-get install -y --no-install-recommends curl \
    && rm -rf /var/lib/apt/lists/*

RUN useradd --system --create-home --shell /usr/sbin/nologin appuser
COPY --from=build /build/target/*.jar app.jar
# O volume de uploads é montado como root por padrão pelo Docker - sem o
# chown, o appuser (que roda o processo) não conseguiria escrever nele.
RUN mkdir -p /app/uploads && chown -R appuser:appuser /app
USER appuser

EXPOSE 8080
ENTRYPOINT ["java", "-jar", "/app/app.jar"]

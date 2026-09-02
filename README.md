# CineDuo

App para casais/duplas organizarem juntos o que querem assistir: um cria uma lista, envia um código de convite para o parceiro entrar, e os dois adicionam filmes, séries e animes, avaliam individualmente (1 a 5) e comentam. Capa e sinopse são buscadas automaticamente (TMDB → OMDb → AniList), com opção de cadastro manual.

Monorepo com dois projetos:

| Pasta | O que é | README |
|---|---|---|
| [`api/`](api) | Backend REST (Java 21 + Spring Boot), autenticação JWT, Postgres/H2 | [api/README.md](api/README.md) |
| [`frontend/`](frontend) | App mobile Android (Flutter/Dart), cliente da API | [frontend/README.md](frontend/README.md) |

## Como rodar

1. Suba a API primeiro — veja [api/README.md](api/README.md) (variáveis de ambiente, `./mvnw spring-boot:run`, sobe em `http://localhost:8080/api`).
2. Rode o app Flutter — veja [frontend/README.md](frontend/README.md) (`flutter pub get && flutter run`; por padrão já aponta para a API rodando localmente via emulador Android).

## Stack

- **API**: Java 21, Spring Boot 4.1, Spring Security (JWT), Spring Data JPA + Flyway, H2 (dev) / PostgreSQL (produção).
- **App**: Flutter/Dart, `provider` para estado, `flutter_secure_storage` para o token de sessão.

## Deploy

`docker-compose.yml` na raiz sobe API + PostgreSQL + Caddy (proxy reverso com HTTPS automático via Let's Encrypt) em uma VM:

```bash
cp .env.production.example .env   # preencha DOMAIN, DB_PASSWORD, JWT_SECRET, etc.
docker compose up -d --build
```

O app Flutter não roda nessa VM — é compilado (`flutter build apk`) e instalado direto nos celulares, apontando para o domínio configurado (veja "Apontar para a API" em [frontend/README.md](frontend/README.md)).

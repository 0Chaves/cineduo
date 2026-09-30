# Nossa Lista — API

Backend de um app para casais/duplas organizarem juntos o que querem assistir: um cria uma lista, envia um código para o parceiro entrar, e os dois adicionam filmes, séries e animes, avaliam individualmente (1 a 5) e comentam. Os dados de capa/sinopse são buscados automaticamente em fontes externas (com fallback entre elas).

Cliente oficial: o app Flutter em [`../frontend`](../frontend).

## Stack

- Java 21, Spring Boot 4.1 (Spring Framework 7 / Spring Security 7.1)
- Spring Data JPA + Flyway (migrações versionadas)
- H2 em memória (perfil `dev`) / PostgreSQL (perfil `producao`)
- Autenticação stateless via JWT (`com.auth0:java-jwt`)
- Hash de senha com Argon2id (`de.mkammerer:argon2-jvm`)
- `RestClient` (Spring) para consumir TMDB, OMDb (REST) e AniList (GraphQL)
- Lombok

## Como rodar

### Pré-requisitos

- JDK 21
- Não precisa ter Maven instalado — o projeto usa o Maven Wrapper (`mvnw`/`mvnw.cmd`)

### 1. Configurar variáveis de ambiente

Copie `.env.example` para `.env` nesta pasta (`api/`) e preencha:

```
TMDB_API_KEY=
TMDB_API_READ_ACCESS_TOKEN=
OMDB_API_KEY=
```

- `.env` **não é lido nativamente pelo Spring Boot** — existe um `EnvironmentPostProcessor` próprio (`DotenvEnvironmentPostProcessor`) que carrega esse arquivo no boot, se ele existir. Ele nunca é versionado (está no `.gitignore`).
- Nenhuma chave é obrigatória para rodar: sem `TMDB_API_KEY`/`OMDB_API_KEY`, esses dois provedores são pulados automaticamente na busca externa e a AniList (animes) continua funcionando normalmente, já que não exige chave.
  - TMDB: crie uma conta e gere a chave em https://www.themoviedb.org/settings/api
  - OMDb: gere a chave gratuita em https://www.omdbapi.com/apikey.aspx

### 2. Subir a aplicação (perfil `dev`, banco H2 em memória)

```bash
./mvnw spring-boot:run
```

O perfil `dev` é o ativo por padrão (`spring.profiles.active: dev` no `application.yml`). Ele:
- usa H2 em memória (banco é recriado do zero a cada restart — nada persiste entre execuções);
- roda as migrações Flyway automaticamente no startup;
- expõe o H2 Console em `http://localhost:8080/api/h2-console` (JDBC URL `jdbc:h2:mem:listadb`, usuário `sa`, sem senha).

A API sobe em `http://localhost:8080/api` (o `context-path` é `/api` — todas as rotas abaixo já incluem esse prefixo).

### 3. Rodar os testes

```bash
./mvnw test
```

### 4. Perfil `producao` (PostgreSQL)

Ative com `-Dspring-boot.run.profiles=producao` (ou `SPRING_PROFILES_ACTIVE=producao`) e configure, além das chaves das APIs externas:

| Variável | Obrigatória em `producao`? | Descrição |
|---|---|---|
| `JWT_SECRET` | Sim (sem fallback — o boot falha se faltar) | Segredo HMAC usado para assinar/validar os tokens JWT |
| `DB_PASSWORD` | Sim | Senha do PostgreSQL |
| `DB_HOST` | Não (default `localhost`) | Host do PostgreSQL — no docker-compose da raiz é injetado como `db` |
| `DB_PORT` | Não (default `5432`) | Porta do PostgreSQL |
| `DB_NAME` | Não (default `listadb`) | Nome do banco |
| `DB_USER` | Não (default `postgres`) | Usuário do PostgreSQL |
| `TMDB_API_KEY` | Não | Chave da API do TMDB (v3) |
| `TMDB_API_READ_ACCESS_TOKEN` | Não | Token de leitura v4 do TMDB (guardado para uso futuro — hoje o provedor usa só `TMDB_API_KEY`) |
| `OMDB_API_KEY` | Não | Chave da API do OMDb |

Para subir a API + PostgreSQL + HTTPS de uma vez (produção), use o [docker-compose.yml](../docker-compose.yml) na raiz do repositório.

No perfil `dev`, `JWT_SECRET` tem um valor padrão só para desenvolvimento local — nunca use esse fallback fora do `dev`.

## Fluxo de uso

1. **Cadastro/login** — cada pessoa cria sua própria conta (`POST /auth/register`) e recebe um token JWT. Login subsequente é `POST /auth/login`. O token vai no header `Authorization: Bearer <token>` em toda rota protegida.
2. **Criar ou entrar numa lista** — uma pessoa cria a lista (`POST /listas`) e recebe um `codigoConvite`. A outra usa `POST /listas/entrar` com esse código. Cada lista tem no máximo **2 membros**, e cada usuário só pode participar de **1 lista por vez**.
3. **Adicionar um título** — somente por busca externa:
   - **Busca externa**: `GET /midias/buscar-externo?titulo=...&tipo=FILME|SERIE|ANIME` retorna candidatos (sem salvar nada); a pessoa escolhe um e confirma com `POST /midias/externo`, que busca os dados completos na fonte escolhida e persiste.
4. **Organizar** — cada mídia tem um `status` (`FILA` → `ASSISTINDO` → `ASSISTIDO`/`DESISTIDO`), alterado via `PATCH /midias/{id}/status`. Ao marcar como `ASSISTIDO`, a data é registrada automaticamente com o momento atual, mas pode ser informada manualmente (campo opcional `dataAssistido`) para o caso de estar cadastrando um título assistido em outra ocasião; datas no futuro são rejeitadas.
5. **Avaliar e comentar** — cada membro da lista avalia individualmente de 1 a 5 (`PUT /midias/{id}/notas`, um valor por pessoa por mídia — reavaliar atualiza a nota, não duplica) e pode deixar comentários (`POST /midias/{id}/comentarios`), formando uma linha do tempo de comentários por título.

Tudo que envolve uma mídia específica (ver, avaliar, comentar, apagar) só é permitido para quem é membro da lista dona daquele título — qualquer outro usuário autenticado recebe `403`.

## Endpoints

Todas as rotas abaixo têm o prefixo `/api`. As marcadas com 🔒 exigem `Authorization: Bearer <token>`.

### Autenticação (`/auth`)

| Método | Rota | Descrição |
|---|---|---|
| POST | `/auth/register` | Cria uma conta (`nome`, `email`, `password`, mínimo 8 caracteres). Devolve token + dados do usuário. |
| POST | `/auth/login` | Autentica com `email`/`password`. Devolve token + dados do usuário. Usuário inativo (`ativo=false`) recebe `403`; credenciais erradas, `401`. |

### Usuário 🔒 (`/usuario`)

| Método | Rota | Descrição |
|---|---|---|
| GET | `/usuario/me` | Dados do usuário autenticado (usado pra restaurar sessão a partir do token salvo). |

### Lista 🔒 (`/listas`)

| Método | Rota | Descrição |
|---|---|---|
| POST | `/listas` | Cria uma lista (`nome`). Quem cria já entra como membro. Falha com `400` se o usuário já participa de outra lista. |
| POST | `/listas/entrar` | Entra numa lista existente via `codigoConvite`. `404` se o código não existir, `400` se o usuário já está em outra lista ou se a lista já tem 2 membros. |
| GET | `/listas/minha` | Dados da lista do usuário autenticado, com os membros. `404` se ele ainda não participa de nenhuma. |

### Mídia (filme/série/anime) 🔒 (`/midias`)

| Método | Rota | Descrição |
|---|---|---|
| GET | `/midias/buscar-externo?titulo=&tipo=` | Busca em TMDB → OMDb → AniList (nessa ordem, primeiro que achar resultado vence; anime só é buscado na AniList). Não salva nada, devolve uma lista de candidatos. |
| POST | `/midias/externo` | Associa a mídia escolhida (`origem`, `idExterno`, `tipo`) à lista do usuário. Se o título já está no catálogo (outra lista já adicionou), só cria a associação, sem duplicar conteúdo nem rebuscar na fonte; senão busca os dados completos antes de salvar. `400` se esse título já foi adicionado à lista. |
| GET | `/midias?status=` | Lista as mídias da lista do usuário, mais recentes primeiro. `status` opcional (`FILA`, `ASSISTINDO`, `ASSISTIDO`, `DESISTIDO`) filtra por tag. |
| GET | `/midias/{id}` | Detalhe de uma mídia, com as notas de cada membro embutidas. |
| PATCH | `/midias/{id}/status` | Atualiza o status (`status` obrigatório). Marcar como `ASSISTIDO` grava a data automaticamente (momento atual) a menos que `dataAssistido` (opcional, ISO-8601) seja informado — útil para reeditar a data ou cadastrar um título assistido antes; `400` se a data informada for no futuro. Sair de `ASSISTIDO` limpa essa data. |
| DELETE | `/midias/{id}` | Remove a mídia da lista do usuário. Como o conteúdo é compartilhado entre listas, o título em si só é apagado de fato quando a última lista que o tinha o remove. `204` sem corpo. |
| PUT | `/midias/{id}/notas` | Cria ou atualiza a nota (1 a 5) do usuário autenticado para essa mídia. |
| GET | `/midias/{id}/comentarios` | Lista os comentários da mídia, em ordem cronológica. |
| POST | `/midias/{id}/comentarios` | Adiciona um comentário (`texto`). |
| DELETE | `/midias/{id}/comentarios/{comentarioId}` | Remove um comentário — só quem escreveu pode apagar (`403` caso contrário). |

## Modelo de domínio

- **Usuario** — conta de login. `role` (`USER`/`ADMIN`), `ativo` (controla se consegue logar/usar tokens existentes — hoje todo mundo nasce ativo, não há endpoint de desativação ainda).
- **Lista** — a lista compartilhada da dupla. Tem um `codigoConvite` único de 8 caracteres (sem `0/O/1/I/L`, pra evitar confusão na hora de digitar).
- **Midia** — conteúdo compartilhado entre listas: um filme/série/anime é salvo uma única vez (`tipo`: `FILME`/`SERIE`/`ANIME`) mesmo que várias listas o tenham, identificado por `origem`+`idExterno`+`tipo` (`origem`: `TMDB`/`OMDB`/`ANILIST`; `MANUAL` só existe em registros antigos, o cadastro manual foi removido). Não guarda status nem quem adicionou — isso é por lista, ver MidiaLista.
- **MidiaLista** — associação entre uma Midia e uma lista: status (`FILA`/`ASSISTINDO`/`ASSISTIDO`/`DESISTIDO`), data assistida e quem adicionou, específicos daquela lista.
- **Nota** — nota de 1 a 5 de um usuário para uma mídia (uma por pessoa por título).
- **Comentario** — comentário de texto livre, vários por mídia, ordenados por data.

## Busca externa: TMDB → OMDb → AniList

A busca tenta as fontes nessa ordem, pulando qualquer uma sem chave configurada, e usa a primeira que devolver resultado:

1. **TMDB** — filmes e séries, cobre bem catálogo ocidental, sinopse já em português.
2. **OMDb** — segunda opção pra filme/série, dados vindos do IMDb (a busca `s=` não traz sinopse; ela só é buscada na segunda chamada, quando o título é efetivamente escolhido).
3. **AniList** — usada só para `tipo=ANIME`, via API GraphQL pública (`https://graphql.anilist.co`). É a única que **não precisa de chave**. A sinopse vem em inglês (a API não tem tradução para português) e pode conter uma nota "(Source: ...)" no final, herdada da fonte original.

> Já usamos o Jikan (wrapper do MyAnimeList) para animes, mas trocamos pela AniList: a API do Jikan está a caminho de ser descontinuada, e a AniList preserva a mesma vantagem que o Jikan tinha no design — busca pública sem exigir nenhuma chave configurada.

Nem IMDB nem JustWatch têm API pública, por isso não fazem parte dessa lista.

## Segurança

- Login via **email + senha**, senha em hash Argon2id.
- Sessão stateless: cada request autenticado leva `Authorization: Bearer <token JWT>` (expira em 24h).
- Usuário inativo (`ativo=false`) é barrado tanto no login (rejeitado automaticamente pelo Spring Security) quanto num token antigo já emitido (checado a cada request pelo filtro JWT).
- Autorização por lista: acessar/alterar uma mídia exige ser um dos 2 membros da lista dona dela — não é baseado em `role`, é checado a cada operação.
- Erros sempre voltam no mesmo formato JSON:
  ```json
  {
    "timestamp": "2026-09-01T02:34:56Z",
    "status": 403,
    "erro": "Forbidden",
    "mensagem": "Você não é membro desta lista.",
    "caminho": "/api/midias/1"
  }
  ```

## Estrutura do projeto

```
src/main/java/com/nossa_lista/
├── config/       # CORS, carregamento do .env
├── controller/   # endpoints REST
├── domain/       # entidades JPA
├── dto/          # requests/responses (records)
├── enums/        # UserRole, TipoMidia, StatusMidia, OrigemMidia
├── exception/    # exceções de domínio + handler global
├── provider/     # integração com TMDB/OMDb/AniList
├── repository/   # Spring Data JPA
├── security/     # JWT, filtros, UserDetailsService
└── service/      # regras de negócio
src/main/resources/db/migration/   # migrações Flyway (V1 a V4)
```

## Limitações conhecidas / próximos passos

- Não há endpoint para sair de uma lista ou trocar de dupla (a lista é definida no momento em que a pessoa entra e não muda).
- Não há verificação de e-mail nem recuperação de senha.
- `ativo` existe e é checado, mas ainda não há um endpoint para desativar/reativar uma conta.
- `TMDB_API_READ_ACCESS_TOKEN` está preparado no `.env` mas o provedor hoje só usa `TMDB_API_KEY` (autenticação v3 por query param).
- O refresh de conteúdo (`POST /admin/midias/atualizar-conteudo`) é disparado manualmente por um admin; rodar automaticamente num horário fixo (`@Scheduled`) fica pra depois.

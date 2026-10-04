-- -----------------------------------------------------------------------------
-- Versão: V17
-- Gêneros de mídia - relação N:N real (não string repetida por mídia):
-- `generos` é uma tabela de referência fixa, `midia_generos` é a associativa
-- pura (só os dois ids). `generos.id` é surrogate key nossa, não o id
-- numérico do TMDB - o id de gênero do TMDB não é nem consistente entre a
-- lista de filme e a de série do próprio TMDB, e colidiria de verdade com uma
-- futura segunda fonte (TVDB). A resolução por nome (não id) é feita em
-- GeneroService.
--
-- Subconjunto curado da lista do TMDB (decidido com o usuário) - fora disso
-- não entra: Cinema TV, Família, História, Kids, News, Sci-Fi & Fantasy,
-- Soap, Talk, War & Politics. "Action & Adventure" (gênero combinado de
-- série do TMDB) também não é uma linha aqui - é tratado como atalho pra
-- Ação + Aventura na hora de resolver (ver GeneroService).
-- -----------------------------------------------------------------------------

CREATE TABLE generos (
    id BIGSERIAL PRIMARY KEY,
    nome VARCHAR(50) NOT NULL UNIQUE
);

INSERT INTO generos (nome) VALUES
    ('Ação'),
    ('Animação'),
    ('Aventura'),
    ('Comédia'),
    ('Crime'),
    ('Documentário'),
    ('Drama'),
    ('Fantasia'),
    ('Faroeste'),
    ('Ficção científica'),
    ('Guerra'),
    ('Mistério'),
    ('Música'),
    ('Reality'),
    ('Romance'),
    ('Terror'),
    ('Thriller');

CREATE TABLE midia_generos (
    midia_id BIGINT NOT NULL REFERENCES midias(id) ON DELETE CASCADE,
    genero_id BIGINT NOT NULL REFERENCES generos(id),
    PRIMARY KEY (midia_id, genero_id)
);

CREATE INDEX idx_midia_generos_genero ON midia_generos(genero_id);

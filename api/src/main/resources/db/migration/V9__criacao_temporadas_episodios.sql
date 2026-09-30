-- -----------------------------------------------------------------------------
-- Versão: V9
-- Criação de temporadas e episódios para tracking individual de progresso em
-- séries/animes. Mídias MANUAL nunca ganham linhas aqui (ver Midia.suportaEpisodios()).
-- -----------------------------------------------------------------------------

CREATE TABLE temporadas (
    id BIGSERIAL PRIMARY KEY,
    midia_id BIGINT NOT NULL REFERENCES midias(id) ON DELETE CASCADE,
    numero INTEGER NOT NULL,
    nome VARCHAR(255),
    criado_em TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT chk_temporadas_numero CHECK (numero >= 0),
    CONSTRAINT uq_temporadas_midia_numero UNIQUE (midia_id, numero)
);

CREATE INDEX idx_temporadas_midia ON temporadas(midia_id);

CREATE TABLE episodios (
    id BIGSERIAL PRIMARY KEY,
    temporada_id BIGINT NOT NULL REFERENCES temporadas(id) ON DELETE CASCADE,
    numero INTEGER NOT NULL,
    titulo VARCHAR(255),
    data_exibicao DATE,
    duracao_minutos INTEGER,
    capa_url VARCHAR(500),
    assistido BOOLEAN NOT NULL DEFAULT FALSE,
    data_assistido TIMESTAMP,
    criado_em TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT chk_episodios_numero CHECK (numero >= 1),
    CONSTRAINT uq_episodios_temporada_numero UNIQUE (temporada_id, numero)
);

CREATE INDEX idx_episodios_temporada ON episodios(temporada_id);

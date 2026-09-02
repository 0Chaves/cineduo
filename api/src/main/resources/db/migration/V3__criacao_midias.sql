-- -----------------------------------------------------------------------------
-- Versão: V3
-- Criação da tabela de mídias (filmes/séries/animes) pertencentes a uma lista
-- -----------------------------------------------------------------------------

CREATE TABLE midias (
    id BIGSERIAL PRIMARY KEY,
    lista_id BIGINT NOT NULL REFERENCES listas(id) ON DELETE CASCADE,
    tipo VARCHAR(20) NOT NULL,
    titulo VARCHAR(255) NOT NULL,
    titulo_original VARCHAR(255),
    sinopse TEXT,
    capa_url VARCHAR(500),
    ano INTEGER,
    status VARCHAR(20) NOT NULL DEFAULT 'FILA',
    data_assistido TIMESTAMP,
    origem VARCHAR(20) NOT NULL,
    id_externo VARCHAR(100),
    adicionado_por BIGINT NOT NULL REFERENCES usuarios(id),
    criado_em TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT chk_midias_tipo CHECK (tipo IN ('FILME', 'SERIE', 'ANIME')),
    CONSTRAINT chk_midias_status CHECK (status IN ('FILA', 'ASSISTINDO', 'ASSISTIDO', 'DESISTIDO')),
    CONSTRAINT chk_midias_origem CHECK (origem IN ('MANUAL', 'TMDB', 'OMDB', 'ANILIST')),
    -- Evita importar o mesmo título externo duas vezes na mesma lista.
    -- NULLs em id_externo (entradas MANUAL) não colidem entre si (comportamento padrão SQL).
    CONSTRAINT uq_midias_lista_origem_externo UNIQUE (lista_id, origem, id_externo)
);

CREATE INDEX idx_midias_lista ON midias(lista_id);
CREATE INDEX idx_midias_status ON midias(status);
CREATE INDEX idx_midias_titulo ON midias(titulo);

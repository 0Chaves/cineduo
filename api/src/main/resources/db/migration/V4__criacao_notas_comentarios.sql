-- -----------------------------------------------------------------------------
-- Versão: V4
-- Criação das tabelas de notas individuais (1-5) e comentários por mídia
-- -----------------------------------------------------------------------------

CREATE TABLE notas (
    id BIGSERIAL PRIMARY KEY,
    nota INT NOT NULL,
    id_midia BIGINT NOT NULL REFERENCES midias(id) ON DELETE CASCADE,
    id_usuario BIGINT NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
    atualizado_em TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT chk_nota CHECK (nota >= 1 AND nota <= 5),
    -- Permite upsert (uma nota por usuário por mídia) em vez de duplicar linha.
    CONSTRAINT uq_notas_midia_usuario UNIQUE (id_midia, id_usuario)
);

CREATE TABLE comentarios (
    id BIGSERIAL PRIMARY KEY,
    texto TEXT NOT NULL,
    id_midia BIGINT NOT NULL REFERENCES midias(id) ON DELETE CASCADE,
    id_usuario BIGINT NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
    criado_em TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_comentarios_midia ON comentarios(id_midia);

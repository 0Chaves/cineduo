-- -----------------------------------------------------------------------------
-- Versão: V11
-- Favoritos: cada usuário marca mídias já assistidas como favoritas (separadas
-- por tipo - filme/série/anime - na tela de perfil). Exclusivo de quem marcou,
-- diferente de nota/comentário que são visíveis pro resto da lista.
-- -----------------------------------------------------------------------------

CREATE TABLE favoritos (
    id BIGSERIAL PRIMARY KEY,
    id_midia BIGINT NOT NULL REFERENCES midias(id) ON DELETE CASCADE,
    id_usuario BIGINT NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
    criado_em TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT uq_favoritos_midia_usuario UNIQUE (id_midia, id_usuario)
);

CREATE INDEX idx_favoritos_usuario ON favoritos(id_usuario);

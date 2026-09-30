-- -----------------------------------------------------------------------------
-- Versão: V5
-- Criação da tabela de refresh tokens - mantém a sessão do usuário viva por
-- muito mais tempo que a validade curta do token de acesso (JWT), sem expor
-- um token de longa duração: guardamos apenas o hash SHA-256 do valor, nunca
-- o valor em si.
-- -----------------------------------------------------------------------------

CREATE TABLE refresh_tokens (
    id BIGSERIAL PRIMARY KEY,
    usuario_id BIGINT NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
    token_hash VARCHAR(64) NOT NULL UNIQUE,
    expira_em TIMESTAMP NOT NULL,
    criado_em TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_refresh_tokens_usuario_id ON refresh_tokens(usuario_id);

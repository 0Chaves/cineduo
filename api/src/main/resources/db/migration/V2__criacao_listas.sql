-- -----------------------------------------------------------------------------
-- Versão: V2
-- Criação da lista compartilhada (dupla) e da tabela de membros
-- -----------------------------------------------------------------------------

CREATE TABLE listas (
    id BIGSERIAL PRIMARY KEY,
    nome VARCHAR(255) NOT NULL,
    codigo_convite VARCHAR(12) NOT NULL UNIQUE,
    criado_por BIGINT NOT NULL REFERENCES usuarios(id),
    criado_em TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_listas_codigo_convite ON listas(codigo_convite);

-- Tabela associativa: mantém "usuarios" livre de qualquer FK para "listas"
-- (evita dependência circular de schema e mantém Usuario focado em autenticação).
-- UNIQUE(usuario_id) sozinho garante duas regras de uma vez: 1 lista por usuário
-- e "não pode entrar duas vezes na mesma lista".
CREATE TABLE membros_lista (
    id BIGSERIAL PRIMARY KEY,
    lista_id BIGINT NOT NULL REFERENCES listas(id) ON DELETE CASCADE,
    usuario_id BIGINT NOT NULL REFERENCES usuarios(id),
    entrou_em TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT uq_membros_lista_usuario UNIQUE (usuario_id)
);

CREATE INDEX idx_membros_lista_lista ON membros_lista(lista_id);

-- -----------------------------------------------------------------------------
-- Versão: V1
-- Criação da tabela de usuários para o sistema de login (Spring Security)
-- -----------------------------------------------------------------------------

CREATE TABLE usuarios (
    id BIGSERIAL PRIMARY KEY,
    nome VARCHAR(255) NOT NULL,
    email VARCHAR(255) NOT NULL UNIQUE,
    password TEXT NOT NULL,
    role VARCHAR(50) NOT NULL DEFAULT 'USER',
    ativo BOOLEAN NOT NULL DEFAULT TRUE,
    criado_em TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Índice no email é essencial pois será usado o tempo todo durante a validação do login e do Token JWT
CREATE INDEX idx_usuarios_email ON usuarios(email);

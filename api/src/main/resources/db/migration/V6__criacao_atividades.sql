-- -----------------------------------------------------------------------------
-- Versão: V6
-- Criação da tabela de atividades (feed de notificações da lista)
-- -----------------------------------------------------------------------------

CREATE TABLE atividades (
    id BIGSERIAL PRIMARY KEY,
    lista_id BIGINT NOT NULL REFERENCES listas(id) ON DELETE CASCADE,
    usuario_id BIGINT NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
    tipo VARCHAR(30) NOT NULL,
    midia_titulo VARCHAR(255) NOT NULL,
    comentario_texto TEXT,
    status_novo VARCHAR(20),
    criado_em TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT chk_atividades_tipo CHECK (tipo IN ('COMENTARIO_ADICIONADO', 'MIDIA_ADICIONADA', 'MIDIA_STATUS_ALTERADA', 'MIDIA_REMOVIDA')),
    CONSTRAINT chk_atividades_status_novo CHECK (status_novo IS NULL OR status_novo IN ('FILA', 'ASSISTINDO', 'ASSISTIDO', 'DESISTIDO'))
);

-- Ordenação do feed é sempre por lista + mais recente primeiro.
CREATE INDEX idx_atividades_lista_criado_em ON atividades(lista_id, criado_em DESC);

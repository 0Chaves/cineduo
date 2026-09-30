-- -----------------------------------------------------------------------------
-- Versão: V12
-- Etapa 1/2 da restruturação de mídia compartilhada entre listas (N:N): cria
-- midias_lista e episodios_assistidos (vazias, com as constraints finais já
-- desde já) e midias.atualizado_em. Relaxa midias.lista_id/status/
-- adicionado_por pra nullable - o código novo não escreve mais nesses campos
-- (migram pra midias_lista); eles só são removidos de fato numa migration
-- futura, depois de rodar o backfill de associações e a deduplicação em
-- produção (ver AdminController: POST /admin/midias/backfill-associacoes e
-- POST /admin/midias/mesclar-duplicatas).
--
-- ORDEM DE ROLLOUT EM PRODUÇÃO (não pular etapa nem inverter ordem):
--   1. Aplicar esta migration + subir o código novo.
--   2. Rodar POST /admin/midias/backfill-associacoes (idempotente) ANTES de
--      liberar uso normal - o código novo só lê por midias_lista.
--   3. Só depois de confirmar que a API está servindo normalmente, rodar
--      POST /admin/midias/mesclar-duplicatas?simulacao=true (preview, não
--      grava nada), revisar o relatório, então sem o parâmetro (grava de verdade).
--   4. Só depois de confirmar o relatório da etapa 3, aplicar a migration de
--      limpeza (remove as colunas antigas de midias/episodios e adiciona
--      UNIQUE(origem, id_externo, tipo)).
-- -----------------------------------------------------------------------------

CREATE TABLE midias_lista (
    id BIGSERIAL PRIMARY KEY,
    lista_id BIGINT NOT NULL REFERENCES listas(id) ON DELETE CASCADE,
    midia_id BIGINT NOT NULL REFERENCES midias(id) ON DELETE CASCADE,
    status VARCHAR(20) NOT NULL DEFAULT 'FILA',
    data_assistido TIMESTAMP,
    adicionado_por BIGINT NOT NULL REFERENCES usuarios(id),
    criado_em TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT chk_midias_lista_status CHECK (status IN ('FILA', 'ASSISTINDO', 'ASSISTIDO', 'DESISTIDO')),
    CONSTRAINT uq_midias_lista_lista_midia UNIQUE (lista_id, midia_id)
);

CREATE INDEX idx_midias_lista_lista ON midias_lista(lista_id);
CREATE INDEX idx_midias_lista_midia ON midias_lista(midia_id);

CREATE TABLE episodios_assistidos (
    id BIGSERIAL PRIMARY KEY,
    lista_id BIGINT NOT NULL REFERENCES listas(id) ON DELETE CASCADE,
    episodio_id BIGINT NOT NULL REFERENCES episodios(id) ON DELETE CASCADE,
    data_assistido TIMESTAMP,

    CONSTRAINT uq_episodios_assistidos_lista_episodio UNIQUE (lista_id, episodio_id)
);

CREATE INDEX idx_episodios_assistidos_lista ON episodios_assistidos(lista_id);

ALTER TABLE midias ADD COLUMN atualizado_em TIMESTAMP;

ALTER TABLE midias ALTER COLUMN lista_id DROP NOT NULL;
ALTER TABLE midias ALTER COLUMN status DROP NOT NULL;
ALTER TABLE midias ALTER COLUMN adicionado_por DROP NOT NULL;

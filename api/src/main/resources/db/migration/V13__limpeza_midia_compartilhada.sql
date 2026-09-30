-- -----------------------------------------------------------------------------
-- Versão: V13
-- Etapa 2/2 (limpeza) da restruturação de mídia compartilhada entre listas -
-- ver V12 e MidiaMigracaoService. Só aplicar depois de confirmar que
-- POST /admin/midias/backfill-associacoes e POST /admin/midias/mesclar-duplicatas
-- já rodaram em produção e os relatórios bateram com o esperado: nenhum código
-- lê ou escreve mais nas colunas removidas aqui desde a V12 (o app inteiro já
-- opera por midias_lista/episodios_assistidos).
--
-- Se ainda sobrar alguma duplicata não resolvida (mesclar-duplicatas não
-- rodou, ou encontrou erro nalgum grupo), o ADD CONSTRAINT final falha e esta
-- migration inteira desfaz sozinha (Flyway roda cada migration numa
-- transação) - a API simplesmente não sobe, sem corromper nada.
-- -----------------------------------------------------------------------------

ALTER TABLE midias DROP CONSTRAINT uq_midias_lista_origem_externo;
ALTER TABLE midias DROP CONSTRAINT chk_midias_status;
DROP INDEX idx_midias_lista;
DROP INDEX idx_midias_status;

ALTER TABLE midias DROP COLUMN lista_id;
ALTER TABLE midias DROP COLUMN status;
ALTER TABLE midias DROP COLUMN data_assistido;
ALTER TABLE midias DROP COLUMN adicionado_por;

-- Chave natural definitiva do catálogo compartilhado (ver MidiaService.adicionarExterno
-- e MidiaMigracaoService) - tipo entra porque o TMDB usa espaços de id numéricos
-- independentes pra filme e série, que podem colidir em valor.
ALTER TABLE midias ADD CONSTRAINT uq_midias_origem_externo_tipo UNIQUE (origem, id_externo, tipo);

ALTER TABLE episodios DROP COLUMN assistido;
ALTER TABLE episodios DROP COLUMN data_assistido;

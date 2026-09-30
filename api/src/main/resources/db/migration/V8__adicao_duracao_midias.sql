-- -----------------------------------------------------------------------------
-- Versão: V8
-- Adição da duração (em minutos) de uma mídia, usada para somar o total de
-- horas assistidas pelo usuário
-- -----------------------------------------------------------------------------

ALTER TABLE midias ADD COLUMN duracao_minutos INTEGER;

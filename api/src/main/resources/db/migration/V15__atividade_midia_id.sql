-- -----------------------------------------------------------------------------
-- Versão: V15
-- Guarda o id da mídia junto da atividade - snapshot sem FK, mesmo motivo de
-- midia_titulo/comentario_texto (ver Atividade): mídia é hard-deleted, então
-- uma FK de verdade ou impediria remover a mídia ou apagaria o histórico da
-- atividade junto. Permite o frontend levar o usuário direto à página da
-- mídia ao tocar numa notificação.
--
-- Fica nulo de propósito tanto em atividades antigas (não dá pra saber a
-- mídia de um snapshot que só guardava o título) quanto nas do tipo
-- MIDIA_REMOVIDA a partir de agora - não há mais mídia pra abrir.
-- -----------------------------------------------------------------------------

ALTER TABLE atividades ADD COLUMN midia_id BIGINT;

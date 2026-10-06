-- -----------------------------------------------------------------------------
-- Versão: V16
-- Remove OMDb e AniList como provedores de catálogo: os dois só geravam
-- episódios genéricos ("Episódio N") sem duração real por episódio, caindo
-- no fallback de duração média da mídia (ver TemporadaSincronizacaoService) -
-- o que deixava o tempo assistido de séries/animes vindos dessas fontes
-- incorreto. TMDB (que traz duração real por episódio) passa a ser o único
-- provedor ativo; TVDB fica preparado como segunda opção futura (ver
-- TvdbProvedorCatalogo, hoje inerte - isDisponivel() fixo false).
--
-- Mídias já existentes com origem OMDB/ANILIST são realocadas para TMDB sem
-- idExterno, em vez de MANUAL: Midia.suportaEpisodios() só exclui origem
-- MANUAL, então manter origem != MANUAL preserva o acesso a temporadas/
-- episódios/EpisodioAssistido já sincronizados (e a precisão do tempo
-- assistido já calculado a partir deles) para quem já tinha esse progresso -
-- exatamente o que este backfill busca proteger, não regredir. idExterno vira
-- nulo de propósito: sem ele, tanto MidiaService.backfillDuracao quanto
-- MidiaAtualizacaoService.atualizarConteudo pulam essas linhas automaticamente
-- (os dois filtram idExterno != null), já que não há mais provedor pra
-- rebuscá-las.
-- -----------------------------------------------------------------------------

UPDATE midias SET origem = 'TMDB', id_externo = NULL WHERE origem IN ('OMDB', 'ANILIST');

ALTER TABLE midias DROP CONSTRAINT chk_midias_origem;
ALTER TABLE midias ADD CONSTRAINT chk_midias_origem CHECK (origem IN ('MANUAL', 'TMDB', 'TVDB'));

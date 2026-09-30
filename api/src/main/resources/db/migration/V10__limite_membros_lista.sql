-- -----------------------------------------------------------------------------
-- Versão: V10
-- Garante em nível de banco que uma lista nunca passa de 2 membros. O
-- PostgreSQL não tem uma forma declarativa de "CHECK no máximo N linhas por
-- grupo", então usamos uma coluna auxiliar de vaga (1 ou 2) com
-- UNIQUE(lista_id, vaga) - mesma técnica já usada em temporadas/episodios
-- (UNIQUE(midia_id, numero)). O criador sempre ocupa a vaga 1 (ver
-- ListaService.criarLista); quem entra com o código ocupa a vaga 2
-- (ListaService.entrarNaLista) - antes disso só havia uma checagem de
-- contagem na aplicação, sem proteção contra duas entradas concorrentes.
-- -----------------------------------------------------------------------------

-- INTEGER, não SMALLINT: MembroLista.vaga é um "int" Java (mesma convenção já
-- usada em Temporada.numero/Episodio.numero) - Hibernate mapeia int -> INTEGER
-- por padrão, e ddl-auto=validate recusa o boot se o tipo da coluna divergir.
ALTER TABLE membros_lista ADD COLUMN vaga INTEGER;

-- Backfill: quem já é membro recebe a vaga pela ordem de entrada.
UPDATE membros_lista m SET vaga = sub.posicao
FROM (
    SELECT id, ROW_NUMBER() OVER (PARTITION BY lista_id ORDER BY entrou_em, id) AS posicao
    FROM membros_lista
) sub
WHERE m.id = sub.id;

ALTER TABLE membros_lista ALTER COLUMN vaga SET NOT NULL;
ALTER TABLE membros_lista ADD CONSTRAINT chk_membros_lista_vaga CHECK (vaga IN (1, 2));
ALTER TABLE membros_lista ADD CONSTRAINT uq_membros_lista_lista_vaga UNIQUE (lista_id, vaga);

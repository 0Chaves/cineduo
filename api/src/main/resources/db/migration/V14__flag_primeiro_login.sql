-- -----------------------------------------------------------------------------
-- Versão: V14
-- Marca explicitamente se o usuário já passou pela configuração inicial de
-- lista (criou ou entrou numa) - ver ListaService.criarLista/entrarNaLista.
-- O frontend passa a decidir se mostra a tela de criar/entrar em lista com
-- base nessa flag (que já vem junto da resposta de login/cadastro), em vez
-- de depender de uma chamada separada (GET /listas/minha) ter tido sucesso
-- bem naquele instante - uma falha passageira nessa chamada não deve mais
-- decidir sozinha se alguém "não tem lista".
--
-- Backfill: quem já é membro de alguma lista (membros_lista) não está mais
-- no primeiro login, mesmo que essa coluna nasça true por padrão pra
-- qualquer linha nova.
-- -----------------------------------------------------------------------------

ALTER TABLE usuarios ADD COLUMN primeiro_login BOOLEAN NOT NULL DEFAULT true;

UPDATE usuarios SET primeiro_login = false
WHERE id IN (SELECT usuario_id FROM membros_lista);

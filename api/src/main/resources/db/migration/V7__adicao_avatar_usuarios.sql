-- -----------------------------------------------------------------------------
-- Versão: V7
-- Adição da foto de perfil (avatar) do usuário
-- -----------------------------------------------------------------------------

ALTER TABLE usuarios ADD COLUMN avatar_url VARCHAR(500);

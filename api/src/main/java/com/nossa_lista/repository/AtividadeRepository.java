package com.nossa_lista.repository;

import com.nossa_lista.domain.Atividade;
import com.nossa_lista.enums.TipoAtividade;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;

public interface AtividadeRepository extends JpaRepository<Atividade, Long> {
    /**
     * Join fetch de usuario: com open-in-view desabilitado, a sessão fecha ao
     * fim da transação e o proxy lazy precisa estar inicializado antes de o
     * Controller montar o DTO.
     */
    @Query("select a from Atividade a join fetch a.usuario where a.lista.id = :listaId order by a.criadoEm desc")
    List<Atividade> findByListaIdComUsuarioOrderByCriadoEmDesc(@Param("listaId") Long listaId);

    /**
     * Candidatas ao backfill de midiaId (ver AtividadeService.backfillMidiaId) -
     * atividades de antes dessa coluna existir (migration V15). MIDIA_REMOVIDA
     * fica de fora de propósito: a mídia já não existia mais no momento em que
     * a atividade foi criada, então não há nada pra recuperar.
     */
    @Query("select a from Atividade a where a.midiaId is null and a.tipo <> :midiaRemovida")
    List<Atividade> findSemMidiaIdExcetoRemovida(@Param("midiaRemovida") TipoAtividade midiaRemovida);
}

package com.nossa_lista.repository;

import com.nossa_lista.domain.Midia;
import com.nossa_lista.enums.OrigemMidia;
import com.nossa_lista.enums.StatusMidia;
import com.nossa_lista.enums.TipoMidia;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

public interface MidiaRepository extends JpaRepository<Midia, Long> {
    /**
     * Variantes com join fetch de adicionadoPor: com open-in-view desabilitado,
     * a sessão fecha ao fim da transação e o proxy lazy precisa estar
     * inicializado antes de o Controller montar o DTO.
     */
    @Query("select m from Midia m join fetch m.adicionadoPor where m.id = :id")
    Optional<Midia> findByIdComAdicionadoPor(@Param("id") Long id);

    @Query("select m from Midia m join fetch m.adicionadoPor where m.lista.id = :listaId order by m.criadoEm desc")
    List<Midia> findByListaIdComAdicionadoPorOrderByCriadoEmDesc(@Param("listaId") Long listaId);

    @Query("select m from Midia m join fetch m.adicionadoPor where m.lista.id = :listaId and m.status = :status order by m.criadoEm desc")
    List<Midia> findByListaIdAndStatusComAdicionadoPorOrderByCriadoEmDesc(@Param("listaId") Long listaId, @Param("status") StatusMidia status);

    /**
     * Leitura com trava de escrita na linha (select ... for update). Toques
     * repetidos no mesmo botão de status disparam PATCHs sobrepostos, e sem a
     * trava todos leem o status antigo antes de qualquer um gravar - cada um
     * conclui que houve mudança e registra a mesma atividade de novo. Com a
     * trava eles se serializam e só o primeiro enxerga uma mudança real.
     */
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select m from Midia m where m.id = :id")
    Optional<Midia> findByIdParaAtualizacao(@Param("id") Long id);

    boolean existsByListaIdAndOrigemAndIdExterno(Long listaId, OrigemMidia origem, String idExterno);

    /** Usado pelo backfill de episódios: mídias que deveriam ter tracking de episódio mas ainda não foram sincronizadas nenhuma vez. */
    @Query("select m from Midia m where m.tipo <> :filme and m.origem <> :manual " +
           "and not exists (select 1 from Temporada t where t.midia = m)")
    List<Midia> findSeriesEAnimesNaoManuaisSemTemporadas(@Param("filme") TipoMidia filme, @Param("manual") OrigemMidia manual);

    /**
     * Mídias importadas (não MANUAL, logo com idExterno) que ainda não têm
     * duracaoMinutos - usado pelo backfill que preenche esse campo nas mídias
     * adicionadas antes dele existir.
     */
    List<Midia> findByDuracaoMinutosIsNullAndOrigemNotAndIdExternoIsNotNull(OrigemMidia origem);
}

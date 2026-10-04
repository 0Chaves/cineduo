package com.nossa_lista.repository;

import com.nossa_lista.domain.MidiaLista;
import com.nossa_lista.enums.StatusMidia;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

public interface MidiaListaRepository extends JpaRepository<MidiaLista, Long> {
    /**
     * Join fetch de midia+adicionadoPor+generos: com open-in-view desabilitado, a
     * sessão fecha ao fim da transação e os proxies lazy precisam estar
     * inicializados antes de o Controller montar o DTO. É por aqui que passa
     * toda checagem de permissão da área de mídia (ver MidiaService.buscarComPermissao).
     * generos é "left join fetch" (não "join"): é a única coleção to-many
     * aqui (midia/adicionadoPor são to-one, não contam pra limite do
     * Hibernate de 1 coleção por query), e precisa ser "left" porque mídia
     * sem nenhum gênero não pode sumir do resultado - "distinct" evita
     * duplicar a MidiaLista quando a mídia tem mais de um gênero.
     */
    @Query("select distinct ml from MidiaLista ml join fetch ml.midia m join fetch ml.adicionadoPor left join fetch m.generos where ml.midia.id = :midiaId and ml.lista.id = :listaId")
    Optional<MidiaLista> findByMidiaIdAndListaId(@Param("midiaId") Long midiaId, @Param("listaId") Long listaId);

    /**
     * Leitura com trava de escrita (select ... for update), mesmo padrão de
     * MidiaRepository.findByIdParaAtualizacao - toques repetidos no mesmo
     * botão de status/episódio se serializam em vez de todos lerem o estado
     * antigo e registrarem a mesma mudança de novo no feed de atividades.
     */
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select ml from MidiaLista ml where ml.midia.id = :midiaId and ml.lista.id = :listaId")
    Optional<MidiaLista> findByMidiaIdAndListaIdParaAtualizacao(@Param("midiaId") Long midiaId, @Param("listaId") Long listaId);

    boolean existsByMidiaIdAndListaId(Long midiaId, Long listaId);

    @Query("select distinct ml from MidiaLista ml join fetch ml.midia m join fetch ml.adicionadoPor left join fetch m.generos where ml.lista.id = :listaId order by ml.criadoEm desc")
    List<MidiaLista> findByListaIdComMidiaEAdicionadoPorOrderByCriadoEmDesc(@Param("listaId") Long listaId);

    @Query("select distinct ml from MidiaLista ml join fetch ml.midia m join fetch ml.adicionadoPor left join fetch m.generos where ml.lista.id = :listaId and ml.status = :status order by ml.criadoEm desc")
    List<MidiaLista> findByListaIdAndStatusComMidiaEAdicionadoPorOrderByCriadoEmDesc(@Param("listaId") Long listaId, @Param("status") StatusMidia status);

    /** Todas as listas que têm uma mídia - usado pra decidir se ela ficou órfã (remover) e pro fan-out de eventos do refresh admin. */
    List<MidiaLista> findByMidiaId(Long midiaId);

    long countByMidiaId(Long midiaId);

    /**
     * Varre o catálogo inteiro (não uma lista específica) - usado pelo
     * backfill de episódios assistidos (ver EpisodioService.backfillEpisodiosAssistidos).
     * join fetch de midia pelo mesmo motivo de findByMidiaIdAndListaId: a
     * sessão fecha antes do loop do backfill ler os campos da mídia.
     */
    @Query("select ml from MidiaLista ml join fetch ml.midia where ml.status = :status")
    List<MidiaLista> findByStatusComMidia(@Param("status") StatusMidia status);
}

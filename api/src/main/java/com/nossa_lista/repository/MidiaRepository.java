package com.nossa_lista.repository;

import com.nossa_lista.domain.Midia;
import com.nossa_lista.enums.OrigemMidia;
import com.nossa_lista.enums.TipoMidia;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

public interface MidiaRepository extends JpaRepository<Midia, Long> {
    /**
     * Chave natural de deduplicação: origem+idExterno sozinhos não bastam -
     * alguns provedores (TMDB) usam espaços de id numéricos independentes
     * para filme e série que podem colidir em valor, então tipo entra na
     * chave. Usado tanto por MidiaService.adicionarExterno (achar/reusar a
     * mídia já persistida) quanto pelo agrupamento de deduplicação.
     * left join fetch de generos pelo mesmo motivo do MidiaListaRepository:
     * com open-in-view desabilitado, adicionarExterno devolve esta Midia pro
     * Controller montar o DTO fora da transação - sem o fetch, o proxy lazy
     * de generos explode (e "left", não "join", senão mídia sem gênero some
     * do resultado em vez de vir com generos vazio).
     */
    @Query("select distinct m from Midia m left join fetch m.generos where m.origem = :origem and m.idExterno = :idExterno and m.tipo = :tipo")
    Optional<Midia> findByOrigemAndIdExternoAndTipo(@Param("origem") OrigemMidia origem, @Param("idExterno") String idExterno, @Param("tipo") TipoMidia tipo);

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

    /** Usado pelo refresh administrativo de conteúdo: toda mídia importada (não MANUAL). */
    List<Midia> findByIdExternoIsNotNull();

    /** Candidatas ao backfill de reclassificação anime - ver MidiaService.backfillTipoAnime. */
    List<Midia> findByOrigemAndTipoAndIdExternoIsNotNull(OrigemMidia origem, TipoMidia tipo);

    /**
     * Usado pelo backfill de Atividade.midiaId: acha a(s) mídia(s) com esse
     * título associadas à lista, pra tentar recuperar o id de atividades
     * antigas (de antes dessa coluna existir - ver migration V15) que só
     * guardam o título como snapshot. Mais de um resultado = título ambíguo
     * nessa lista - o backfill não arrisca escolher errado.
     */
    @Query("select m from Midia m join MidiaLista ml on ml.midia = m where ml.lista.id = :listaId and m.titulo = :titulo")
    List<Midia> findByListaIdAndTitulo(@Param("listaId") Long listaId, @Param("titulo") String titulo);

    /**
     * Mídias que perderam o idExterno na migration V16 (origem OMDB/ANILIST
     * realocada pra TMDB sem id, já que esses provedores deixaram de existir)
     * - candidatas ao backfill que rebusca no TMDB por título e repovoa (ver
     * MidiaService.backfillOrigemPerdida).
     */
    List<Midia> findByOrigemAndIdExternoIsNull(OrigemMidia origem);

    /**
     * Mídias importadas (não MANUAL, com idExterno) sem gênero associado -
     * candidatas ao backfill que rebusca no provedor e resolve gênero pro
     * vocabulário fechado (ver MidiaService.backfillGeneros).
     */
    @Query("select m from Midia m where m.generos is empty and m.origem <> :manual and m.idExterno is not null")
    List<Midia> findSemGenerosNaoManuaisComIdExterno(@Param("manual") OrigemMidia manual);
}

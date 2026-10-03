package com.nossa_lista.repository;

import com.nossa_lista.domain.Temporada;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

public interface TemporadaRepository extends JpaRepository<Temporada, Long> {
    /**
     * "Especiais" (numero 0) sempre por último, mesmo sendo numericamente o
     * menor - convenção usual de apps de tracking (Trakt, Netflix, ...).
     *
     * Sem `distinct` de propósito: o Hibernate 6+ já deduplica a entidade raiz
     * de um join fetch de coleção, e `select distinct` + `order by case ...`
     * é erro no PostgreSQL ("ORDER BY expressions must appear in select list")
     * - o H2 do ambiente de dev aceita, então isso só quebrava em produção.
     */
    @Query("select t from Temporada t join fetch t.episodios where t.midia.id = :midiaId " +
           "order by case when t.numero = 0 then 1 else 0 end, t.numero")
    List<Temporada> findByMidiaIdComEpisodiosOrderByNumero(@Param("midiaId") Long midiaId);

    /**
     * Join fetch de episodios+midia: mesmo motivo de EpisodioRepository.findByIdComTemporadaEMidia -
     * com open-in-view desabilitado, os proxies lazy precisam estar
     * inicializados antes do Service checar a que mídia a temporada pertence
     * e marcar/desmarcar todos os episódios dela de uma vez (ver
     * EpisodioService.marcarTemporada).
     */
    @Query("select t from Temporada t join fetch t.episodios join fetch t.midia where t.id = :temporadaId")
    Optional<Temporada> findByIdComEpisodiosEMidia(@Param("temporadaId") Long temporadaId);
}

package com.nossa_lista.repository;

import com.nossa_lista.domain.Temporada;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;

public interface TemporadaRepository extends JpaRepository<Temporada, Long> {
    /**
     * "Especiais" (numero 0) sempre por último, mesmo sendo numericamente o
     * menor - convenção usual de apps de tracking (Trakt, Netflix, ...).
     */
    @Query("select distinct t from Temporada t join fetch t.episodios where t.midia.id = :midiaId " +
           "order by case when t.numero = 0 then 1 else 0 end, t.numero")
    List<Temporada> findByMidiaIdComEpisodiosOrderByNumero(@Param("midiaId") Long midiaId);
}

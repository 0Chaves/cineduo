package com.nossa_lista.repository;

import com.nossa_lista.domain.Episodio;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

public interface EpisodioRepository extends JpaRepository<Episodio, Long> {
    /**
     * Join fetch de temporada+midia: com open-in-view desabilitado, a sessão
     * fecha ao fim da transação e os proxies lazy precisam estar
     * inicializados antes de o Controller/Service verificar a que mídia o
     * episódio pertence.
     */
    @Query("select e from Episodio e join fetch e.temporada t join fetch t.midia where e.id = :id")
    Optional<Episodio> findByIdComTemporadaEMidia(@Param("id") Long id);

    @Query("select e from Episodio e where e.temporada.midia.id = :midiaId")
    List<Episodio> findByMidiaId(@Param("midiaId") Long midiaId);

    /** Episódios de temporadas regulares, excluindo Especiais (temporada.numero == 0 - ver Temporada). */
    @Query("select e from Episodio e where e.temporada.midia.id = :midiaId and e.temporada.numero <> 0")
    List<Episodio> findByMidiaIdSemEspeciais(@Param("midiaId") Long midiaId);
}

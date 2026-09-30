package com.nossa_lista.repository;

import com.nossa_lista.domain.EpisodioAssistido;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

public interface EpisodioAssistidoRepository extends JpaRepository<EpisodioAssistido, Long> {
    Optional<EpisodioAssistido> findByListaIdAndEpisodioId(Long listaId, Long episodioId);

    /**
     * Todos os episódios assistidos por uma lista, numa mídia - usado pra
     * montar o mapa episodioId->dataAssistido da resposta, pra contar em
     * aplicarStatusDerivado, e pra marcarTodos saber o que já existe (evita
     * um find-or-create por episódio, insere só o que falta).
     */
    @Query("select ea from EpisodioAssistido ea where ea.lista.id = :listaId and ea.episodio.temporada.midia.id = :midiaId")
    List<EpisodioAssistido> findByListaIdAndMidiaId(@Param("listaId") Long listaId, @Param("midiaId") Long midiaId);

    @Query("select coalesce(sum(ea.episodio.duracaoMinutos), 0) from EpisodioAssistido ea " +
           "where ea.lista.id = :listaId and ea.episodio.temporada.midia.id = :midiaId")
    int somarMinutosAssistidos(@Param("listaId") Long listaId, @Param("midiaId") Long midiaId);
}

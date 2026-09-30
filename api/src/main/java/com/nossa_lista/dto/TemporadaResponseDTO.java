package com.nossa_lista.dto;

import com.nossa_lista.domain.Temporada;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;

public record TemporadaResponseDTO(
        Long id,
        int numero,
        String nome,
        List<EpisodioResponseDTO> episodios
) {
    /** `assistidos`: ver EpisodioResponseDTO.from - repassado pra cada episódio da temporada. */
    public static TemporadaResponseDTO from(Temporada temporada, Map<Long, LocalDateTime> assistidos) {
        return new TemporadaResponseDTO(
                temporada.getId(),
                temporada.getNumero(),
                temporada.getNome(),
                temporada.getEpisodios().stream().map(e -> EpisodioResponseDTO.from(e, assistidos)).toList()
        );
    }
}

package com.nossa_lista.dto;

import com.nossa_lista.domain.Temporada;

import java.util.List;

public record TemporadaResponseDTO(
        Long id,
        int numero,
        String nome,
        List<EpisodioResponseDTO> episodios
) {
    public static TemporadaResponseDTO from(Temporada temporada) {
        return new TemporadaResponseDTO(
                temporada.getId(),
                temporada.getNumero(),
                temporada.getNome(),
                temporada.getEpisodios().stream().map(EpisodioResponseDTO::from).toList()
        );
    }
}

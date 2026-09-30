package com.nossa_lista.dto;

import java.util.List;

public record TemporadaExternaDTO(
        int numero,
        String nome,
        List<EpisodioExternoDTO> episodios
) {
}

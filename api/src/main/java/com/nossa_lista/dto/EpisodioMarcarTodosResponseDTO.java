package com.nossa_lista.dto;

import java.util.List;

public record EpisodioMarcarTodosResponseDTO(
        MidiaResponseDTO midia,
        List<TemporadaResponseDTO> temporadas
) {
}

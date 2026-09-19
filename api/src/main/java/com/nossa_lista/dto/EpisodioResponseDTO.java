package com.nossa_lista.dto;

import com.nossa_lista.domain.Episodio;

import java.time.LocalDate;
import java.time.LocalDateTime;

public record EpisodioResponseDTO(
        Long id,
        int numero,
        String titulo,
        LocalDate dataExibicao,
        Integer duracaoMinutos,
        String capaUrl,
        boolean assistido,
        LocalDateTime dataAssistido
) {
    public static EpisodioResponseDTO from(Episodio episodio) {
        return new EpisodioResponseDTO(
                episodio.getId(),
                episodio.getNumero(),
                episodio.getTitulo(),
                episodio.getDataExibicao(),
                episodio.getDuracaoMinutos(),
                episodio.getCapaUrl(),
                episodio.isAssistido(),
                episodio.getDataAssistido()
        );
    }
}

package com.nossa_lista.dto;

import com.nossa_lista.domain.Episodio;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.Map;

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
    /**
     * `assistidos` é o mapa episodioId->dataAssistido *da lista de quem
     * pediu* (ver EpisodioAssistido) - Episodio em si não sabe mais se foi
     * assistido, isso é por lista agora.
     */
    public static EpisodioResponseDTO from(Episodio episodio, Map<Long, LocalDateTime> assistidos) {
        LocalDateTime dataAssistido = assistidos.get(episodio.getId());
        return new EpisodioResponseDTO(
                episodio.getId(),
                episodio.getNumero(),
                episodio.getTitulo(),
                episodio.getDataExibicao(),
                episodio.getDuracaoMinutos(),
                episodio.getCapaUrl(),
                dataAssistido != null,
                dataAssistido
        );
    }
}

package com.nossa_lista.dto;

import java.time.LocalDate;

/**
 * Episódio conforme devolvido por um ProvedorCatalogo.buscarTemporadas -
 * campos podem vir null (TMDB pode não ter duração de um episódio pontual;
 * nesse caso o fallback é responsabilidade de quem persiste).
 */
public record EpisodioExternoDTO(
        int numero,
        String titulo,
        LocalDate dataExibicao,
        Integer duracaoMinutos,
        String capaUrl
) {
}

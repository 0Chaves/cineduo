package com.nossa_lista.dto;

import java.time.LocalDate;

/**
 * Episódio conforme devolvido por um ProvedorCatalogo.buscarTemporadas -
 * campos podem vir null (TMDB pode não ter duração de um episódio pontual;
 * AniList/OMDb nunca preenchem duração aqui de propósito, o fallback é
 * responsabilidade de quem persiste).
 */
public record EpisodioExternoDTO(
        int numero,
        String titulo,
        LocalDate dataExibicao,
        Integer duracaoMinutos,
        String capaUrl
) {
}

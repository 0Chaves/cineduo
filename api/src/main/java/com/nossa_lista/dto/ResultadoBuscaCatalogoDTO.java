package com.nossa_lista.dto;

import com.nossa_lista.enums.OrigemMidia;
import com.nossa_lista.enums.TipoMidia;

/**
 * Formato normalizado para o qual todo ProvedorCatalogo (TMDB/OMDb/AniList) mapeia
 * sua resposta específica, tanto na busca quanto na busca por id.
 */
public record ResultadoBuscaCatalogoDTO(
        OrigemMidia origem,
        String idExterno,
        TipoMidia tipo,
        String titulo,
        String tituloOriginal,
        String sinopse,
        String capaUrl,
        Integer ano,
        Integer duracaoMinutos
) {
}

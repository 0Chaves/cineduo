package com.nossa_lista.provider;

import com.nossa_lista.dto.ResultadoBuscaCatalogoDTO;
import com.nossa_lista.enums.OrigemMidia;
import com.nossa_lista.enums.TipoMidia;

import java.util.List;

/**
 * Fonte externa de metadados de filmes/séries/animes (TMDB, OMDb, AniList, ...).
 * O CatalogoService itera as implementações em ordem (@Order) até achar resultado.
 */
public interface ProvedorCatalogo {

    OrigemMidia getOrigem();

    /** false quando a chave de API não está configurada - o provedor é pulado sem quebrar nada. */
    boolean isDisponivel();

    /** Roteia cada tipo de mídia para o provedor certo (ex: ANIME só para a AniList). */
    boolean suporta(TipoMidia tipo);

    List<ResultadoBuscaCatalogoDTO> buscar(String titulo, TipoMidia tipo);

    ResultadoBuscaCatalogoDTO buscarPorId(String idExterno, TipoMidia tipo);
}

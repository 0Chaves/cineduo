package com.nossa_lista.dto;

import com.nossa_lista.enums.OrigemMidia;
import com.nossa_lista.enums.TipoMidia;

import java.util.List;

/**
 * Formato normalizado para o qual todo ProvedorCatalogo (hoje só TMDB) mapeia
 * sua resposta específica, tanto na busca quanto na busca por id. `generos`
 * é nome cru do provedor, ainda não resolvido pro vocabulário fechado desta
 * aplicação - ver GeneroService.resolverConhecidos, chamado por quem persiste.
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
        Integer duracaoMinutos,
        List<String> generos
) {
}

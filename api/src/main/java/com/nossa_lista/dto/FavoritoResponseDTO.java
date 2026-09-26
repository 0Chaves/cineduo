package com.nossa_lista.dto;

import com.nossa_lista.domain.Favorito;

/**
 * Só o essencial (id do favorito + id da mídia): o app já tem a mídia inteira
 * carregada em memória (mesma lista usada no catálogo) e só precisa cruzar
 * pelo id pra desenhar o card - sem duplicar título/capa/ano aqui.
 */
public record FavoritoResponseDTO(
        Long id,
        Long midiaId
) {
    public static FavoritoResponseDTO from(Favorito favorito) {
        return new FavoritoResponseDTO(favorito.getId(), favorito.getMidia().getId());
    }
}

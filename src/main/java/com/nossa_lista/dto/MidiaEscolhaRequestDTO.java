package com.nossa_lista.dto;

import com.nossa_lista.enums.OrigemMidia;
import com.nossa_lista.enums.TipoMidia;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;

/**
 * Requisição para persistir a mídia escolhida a partir de um resultado de
 * GET /midias/buscar-externo (segunda etapa do fluxo de busca em duas chamadas).
 */
public record MidiaEscolhaRequestDTO(
        @NotNull(message = "A origem não pode ser vazia")
        OrigemMidia origem,

        @NotBlank(message = "O id externo não pode ser vazio")
        String idExterno,

        @NotNull(message = "O tipo não pode ser vazio")
        TipoMidia tipo
) {
}

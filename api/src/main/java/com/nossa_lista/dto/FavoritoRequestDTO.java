package com.nossa_lista.dto;

import jakarta.validation.constraints.NotNull;

public record FavoritoRequestDTO(
        @NotNull(message = "midiaId é obrigatório")
        Long midiaId
) {
}

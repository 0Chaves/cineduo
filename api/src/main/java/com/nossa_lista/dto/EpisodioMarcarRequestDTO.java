package com.nossa_lista.dto;

import jakarta.validation.constraints.NotNull;

public record EpisodioMarcarRequestDTO(
        @NotNull(message = "O campo assistido não pode ser vazio")
        Boolean assistido
) {
}

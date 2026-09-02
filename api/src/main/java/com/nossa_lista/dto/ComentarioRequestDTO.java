package com.nossa_lista.dto;

import jakarta.validation.constraints.NotBlank;

public record ComentarioRequestDTO(
        @NotBlank(message = "O comentário não pode ser vazio")
        String texto
) {
}

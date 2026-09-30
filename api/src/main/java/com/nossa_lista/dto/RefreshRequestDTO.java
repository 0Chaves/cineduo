package com.nossa_lista.dto;

import jakarta.validation.constraints.NotBlank;

public record RefreshRequestDTO(
        @NotBlank(message = "O refreshToken não pode ser vazio")
        String refreshToken
) {
}

package com.nossa_lista.dto;

import jakarta.validation.constraints.NotBlank;

public record ListaCreateRequestDTO(
        @NotBlank(message = "O nome da lista não pode ser vazio")
        String nome
) {
}

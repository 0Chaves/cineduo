package com.nossa_lista.dto;

import jakarta.validation.constraints.NotBlank;

public record EntrarListaRequestDTO(
        @NotBlank(message = "O código de convite não pode ser vazio")
        String codigoConvite
) {
}

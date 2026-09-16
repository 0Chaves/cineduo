package com.nossa_lista.dto;

import com.nossa_lista.enums.TipoMidia;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;

public record MidiaManualRequestDTO(
        @NotNull(message = "O tipo não pode ser vazio")
        TipoMidia tipo,

        @NotBlank(message = "O título não pode ser vazio")
        String titulo,

        String tituloOriginal,
        String sinopse,
        String capaUrl,
        Integer ano,
        Integer duracaoMinutos
) {
}

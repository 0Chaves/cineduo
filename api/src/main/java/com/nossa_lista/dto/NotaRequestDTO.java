package com.nossa_lista.dto;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;

public record NotaRequestDTO(
        @Min(value = 1, message = "A nota mínima é 1")
        @Max(value = 5, message = "A nota máxima é 5")
        int nota
) {
}

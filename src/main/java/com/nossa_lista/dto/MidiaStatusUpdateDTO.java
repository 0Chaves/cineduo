package com.nossa_lista.dto;

import com.nossa_lista.enums.StatusMidia;
import jakarta.validation.constraints.NotNull;

public record MidiaStatusUpdateDTO(
        @NotNull(message = "O status não pode ser vazio")
        StatusMidia status
) {
}

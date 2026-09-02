package com.nossa_lista.dto;

import com.nossa_lista.enums.StatusMidia;
import jakarta.validation.constraints.NotNull;

import java.time.LocalDateTime;

public record MidiaStatusUpdateDTO(
        @NotNull(message = "O status não pode ser vazio")
        StatusMidia status,

        /**
         * Opcional: só relevante quando status = ASSISTIDO. Permite registrar que o
         * título foi assistido numa data no passado (ex: adicionando um título já
         * visto antes) em vez de assumir sempre o momento atual.
         */
        LocalDateTime dataAssistido
) {
}

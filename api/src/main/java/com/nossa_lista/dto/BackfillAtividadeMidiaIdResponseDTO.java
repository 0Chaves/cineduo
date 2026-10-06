package com.nossa_lista.dto;

public record BackfillAtividadeMidiaIdResponseDTO(
        int totalEncontrado,
        int atualizados,
        int semCorrespondencia,
        int ambiguos
) {
}

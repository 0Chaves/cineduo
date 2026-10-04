package com.nossa_lista.dto;

import java.util.List;

public record BackfillGenerosResponseDTO(
        int totalEncontrado,
        int atualizadas,
        List<BackfillDuracaoItemDTO> semGenero,
        List<BackfillDuracaoItemDTO> comErro
) {
}

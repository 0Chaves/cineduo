package com.nossa_lista.dto;

import java.util.List;

public record BackfillDuracaoResponseDTO(
        int totalEncontrado,
        int atualizados,
        List<BackfillDuracaoItemDTO> semDuracaoNoProvedor,
        List<BackfillDuracaoItemDTO> comErro
) {
}

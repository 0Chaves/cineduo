package com.nossa_lista.dto;

import java.util.List;

public record BackfillTipoAnimeResponseDTO(
        int totalEncontrado,
        int reclassificados,
        List<BackfillDuracaoItemDTO> comErro
) {
}

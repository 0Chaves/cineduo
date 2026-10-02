package com.nossa_lista.dto;

import java.util.List;

public record BackfillEpisodiosAssistidosResponseDTO(
        int totalAssistidas,
        int elegiveis,
        int completadas,
        List<BackfillDuracaoItemDTO> semEpisodios,
        List<BackfillDuracaoItemDTO> comErro
) {
}

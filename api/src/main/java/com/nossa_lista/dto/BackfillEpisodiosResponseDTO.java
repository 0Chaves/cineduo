package com.nossa_lista.dto;

import java.util.List;

public record BackfillEpisodiosResponseDTO(
        int totalEncontrado,
        int sincronizados,
        int marcadosComoAssistido,
        List<BackfillDuracaoItemDTO> semEpisodiosNoProvedor,
        List<BackfillDuracaoItemDTO> comErro
) {
}

package com.nossa_lista.dto;

import java.util.List;

public record BackfillOrigemPerdidaResponseDTO(
        int totalEncontrado,
        int repovoadas,
        List<BackfillDuracaoItemDTO> naoEncontradas,
        List<BackfillDuracaoItemDTO> ambiguas,
        List<BackfillDuracaoItemDTO> precisamMesclarManualmente,
        List<BackfillDuracaoItemDTO> comErro
) {
}

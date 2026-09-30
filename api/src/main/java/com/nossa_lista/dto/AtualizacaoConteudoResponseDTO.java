package com.nossa_lista.dto;

import java.util.List;

public record AtualizacaoConteudoResponseDTO(
        int totalVerificado,
        int atualizados,
        int comEpisodiosNovos,
        List<BackfillDuracaoItemDTO> comErro
) {
}

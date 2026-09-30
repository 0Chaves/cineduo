package com.nossa_lista.dto;

import java.util.List;

public record MigracaoCatalogoResponseDTO(
        boolean simulacao,
        int midiasAntes,
        int gruposDuplicados,
        int midiasRemovidas,
        int registrosRepontados,
        int progressosDeEpisodioMigrados,
        List<MigracaoErroDTO> erros
) {
}

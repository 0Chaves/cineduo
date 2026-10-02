package com.nossa_lista.dto;

import com.nossa_lista.domain.Atividade;
import com.nossa_lista.enums.StatusMidia;
import com.nossa_lista.enums.TipoAtividade;

import java.time.LocalDateTime;

public record AtividadeResponseDTO(
        Long id,
        TipoAtividade tipo,
        UsuarioResponseDTO usuario,
        String midiaTitulo,
        Long midiaId,
        String comentarioTexto,
        StatusMidia statusNovo,
        LocalDateTime criadoEm
) {
    public static AtividadeResponseDTO from(Atividade atividade) {
        return new AtividadeResponseDTO(
                atividade.getId(),
                atividade.getTipo(),
                UsuarioResponseDTO.from(atividade.getUsuario()),
                atividade.getMidiaTitulo(),
                atividade.getMidiaId(),
                atividade.getComentarioTexto(),
                atividade.getStatusNovo(),
                atividade.getCriadoEm()
        );
    }
}

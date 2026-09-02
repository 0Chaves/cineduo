package com.nossa_lista.dto;

import com.nossa_lista.domain.Nota;

import java.time.LocalDateTime;

public record NotaResponseDTO(
        Long id,
        UsuarioResponseDTO usuario,
        int nota,
        LocalDateTime atualizadoEm
) {
    public static NotaResponseDTO from(Nota nota) {
        return new NotaResponseDTO(
                nota.getId(),
                UsuarioResponseDTO.from(nota.getUsuario()),
                nota.getNota(),
                nota.getAtualizadoEm()
        );
    }
}

package com.nossa_lista.dto;

import com.nossa_lista.domain.Comentario;

import java.time.LocalDateTime;

public record ComentarioResponseDTO(
        Long id,
        UsuarioResponseDTO usuario,
        String texto,
        LocalDateTime criadoEm
) {
    public static ComentarioResponseDTO from(Comentario comentario) {
        return new ComentarioResponseDTO(
                comentario.getId(),
                UsuarioResponseDTO.from(comentario.getUsuario()),
                comentario.getTexto(),
                comentario.getCriadoEm()
        );
    }
}

package com.nossa_lista.dto;

public record AuthResponseDTO(
        String token,
        UsuarioResponseDTO usuario
) {
}

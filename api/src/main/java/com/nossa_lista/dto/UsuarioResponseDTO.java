package com.nossa_lista.dto;

import com.nossa_lista.domain.Usuario;
import com.nossa_lista.enums.UserRole;

import java.time.LocalDateTime;

public record UsuarioResponseDTO(
        Long id,
        String nome,
        String email,
        UserRole role,
        boolean ativo,
        LocalDateTime criadoEm,
        String avatarUrl,
        boolean primeiroLogin
) {
    public static UsuarioResponseDTO from(Usuario usuario) {
        return new UsuarioResponseDTO(
                usuario.getId(),
                usuario.getNome(),
                usuario.getEmail(),
                usuario.getRole(),
                usuario.isAtivo(),
                usuario.getCriadoEm(),
                usuario.getAvatarUrl(),
                usuario.isPrimeiroLogin()
        );
    }
}

package com.nossa_lista.dto;

import com.nossa_lista.domain.Lista;
import com.nossa_lista.domain.Usuario;

import java.time.LocalDateTime;
import java.util.List;

public record ListaResponseDTO(
        Long id,
        String nome,
        String codigoConvite,
        UsuarioResponseDTO criadoPor,
        List<UsuarioResponseDTO> membros,
        LocalDateTime criadoEm
) {
    public static ListaResponseDTO from(Lista lista, List<Usuario> membros) {
        return new ListaResponseDTO(
                lista.getId(),
                lista.getNome(),
                lista.getCodigoConvite(),
                UsuarioResponseDTO.from(lista.getCriadoPor()),
                membros.stream().map(UsuarioResponseDTO::from).toList(),
                lista.getCriadoEm()
        );
    }
}

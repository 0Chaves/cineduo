package com.nossa_lista.dto;

import com.nossa_lista.domain.Midia;
import com.nossa_lista.domain.Nota;
import com.nossa_lista.enums.OrigemMidia;
import com.nossa_lista.enums.StatusMidia;
import com.nossa_lista.enums.TipoMidia;

import java.time.LocalDateTime;
import java.util.List;

public record MidiaResponseDTO(
        Long id,
        TipoMidia tipo,
        String titulo,
        String tituloOriginal,
        String sinopse,
        String capaUrl,
        Integer ano,
        Integer duracaoMinutos,
        StatusMidia status,
        LocalDateTime dataAssistido,
        OrigemMidia origem,
        String idExterno,
        UsuarioResponseDTO adicionadoPor,
        List<NotaResponseDTO> notas,
        int minutosEpisodiosAssistidos,
        LocalDateTime criadoEm
) {
    public static MidiaResponseDTO from(Midia midia, List<Nota> notas, int minutosEpisodiosAssistidos) {
        return new MidiaResponseDTO(
                midia.getId(),
                midia.getTipo(),
                midia.getTitulo(),
                midia.getTituloOriginal(),
                midia.getSinopse(),
                midia.getCapaUrl(),
                midia.getAno(),
                midia.getDuracaoMinutos(),
                midia.getStatus(),
                midia.getDataAssistido(),
                midia.getOrigem(),
                midia.getIdExterno(),
                UsuarioResponseDTO.from(midia.getAdicionadoPor()),
                notas.stream().map(NotaResponseDTO::from).toList(),
                minutosEpisodiosAssistidos,
                midia.getCriadoEm()
        );
    }
}

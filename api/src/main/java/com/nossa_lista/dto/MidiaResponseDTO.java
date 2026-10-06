package com.nossa_lista.dto;

import com.nossa_lista.domain.Genero;
import com.nossa_lista.domain.Midia;
import com.nossa_lista.domain.MidiaLista;
import com.nossa_lista.domain.Nota;
import com.nossa_lista.enums.OrigemMidia;
import com.nossa_lista.enums.StatusMidia;
import com.nossa_lista.enums.TipoMidia;

import java.time.LocalDateTime;
import java.util.List;

/**
 * Combina Midia (conteúdo compartilhado) + MidiaLista (status/dataAssistido/
 * adicionadoPor/criadoEm, específicos da lista de quem pediu) num único DTO
 * flat - o formato exposto pro app não muda, só passa a ser montado a partir
 * de duas entidades em vez de uma.
 */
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
        LocalDateTime criadoEm,
        List<String> generos
) {
    public static MidiaResponseDTO from(MidiaLista item, List<Nota> notas, int minutosEpisodiosAssistidos) {
        Midia midia = item.getMidia();
        return new MidiaResponseDTO(
                midia.getId(),
                midia.getTipo(),
                midia.getTitulo(),
                midia.getTituloOriginal(),
                midia.getSinopse(),
                midia.getCapaUrl(),
                midia.getAno(),
                midia.getDuracaoMinutos(),
                item.getStatus(),
                item.getDataAssistido(),
                midia.getOrigem(),
                midia.getIdExterno(),
                UsuarioResponseDTO.from(item.getAdicionadoPor()),
                notas.stream().map(NotaResponseDTO::from).toList(),
                minutosEpisodiosAssistidos,
                item.getCriadoEm(),
                midia.getGeneros().stream().map(Genero::getNome).sorted().toList()
        );
    }
}

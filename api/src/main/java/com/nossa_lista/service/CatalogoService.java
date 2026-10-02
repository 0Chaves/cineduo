package com.nossa_lista.service;

import com.nossa_lista.dto.ResultadoBuscaCatalogoDTO;
import com.nossa_lista.dto.TemporadaExternaDTO;
import com.nossa_lista.enums.OrigemMidia;
import com.nossa_lista.enums.TipoMidia;
import com.nossa_lista.exception.RecursoNaoEncontradoException;
import com.nossa_lista.provider.ProvedorCatalogo;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

import java.util.List;

/**
 * Orquestra os ProvedorCatalogo (ordem fixada pelos @Order de cada implementação:
 * hoje só TMDB; TVDB entra como segunda opção no futuro, ver TvdbProvedorCatalogo).
 * Roda perfeitamente sem nenhuma chave configurada - o provedor fica indisponível
 * e é pulado, e a busca devolve lista vazia.
 */
@Service
@RequiredArgsConstructor
public class CatalogoService {

    private final List<ProvedorCatalogo> provedores;

    public List<ResultadoBuscaCatalogoDTO> buscar(String titulo) {
        for (ProvedorCatalogo provedor : provedores) {
            if (!provedor.isDisponivel()) {
                continue;
            }
            List<ResultadoBuscaCatalogoDTO> resultados = provedor.buscar(titulo);
            if (!resultados.isEmpty()) {
                return resultados;
            }
        }
        return List.of();
    }

    public ResultadoBuscaCatalogoDTO buscarPorId(OrigemMidia origem, String idExterno, TipoMidia tipo) {
        return provedores.stream()
                .filter(provedor -> provedor.getOrigem() == origem)
                .findFirst()
                .orElseThrow(() -> new RecursoNaoEncontradoException("Provedor não suportado: " + origem))
                .buscarPorId(idExterno, tipo);
    }

    /**
     * Diferente de buscarPorId: nunca lança exceção. Lista vazia cobre tanto
     * "nenhum provedor registrado para esta origem" (caso de MANUAL) quanto
     * "provedor não tem dado de episódio disponível para este título".
     */
    public List<TemporadaExternaDTO> buscarTemporadas(OrigemMidia origem, String idExterno, TipoMidia tipo) {
        return provedores.stream()
                .filter(provedor -> provedor.getOrigem() == origem)
                .findFirst()
                .filter(ProvedorCatalogo::isDisponivel)
                .map(provedor -> provedor.buscarTemporadas(idExterno, tipo))
                .orElse(List.of());
    }
}

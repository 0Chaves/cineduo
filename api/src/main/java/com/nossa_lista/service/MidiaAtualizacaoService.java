package com.nossa_lista.service;

import com.nossa_lista.domain.Genero;
import com.nossa_lista.domain.Midia;
import com.nossa_lista.domain.MidiaLista;
import com.nossa_lista.dto.AtualizacaoConteudoResponseDTO;
import com.nossa_lista.dto.BackfillDuracaoItemDTO;
import com.nossa_lista.dto.ResultadoBuscaCatalogoDTO;
import com.nossa_lista.repository.MidiaListaRepository;
import com.nossa_lista.repository.MidiaRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.Objects;
import java.util.Set;

/**
 * Refresh de conteúdo de mídias já cadastradas (ex: uma série ganhou episódios
 * novos, uma sinopse foi corrigida) - rechama o provedor de origem e atualiza
 * o que mudou, avisando via SSE todas as listas que têm aquele título (pode
 * ser mais de uma agora que Midia é compartilhada). Separado de MidiaService
 * de propósito, mesmo espírito de TemporadaSincronizacaoService ser separado
 * de EpisodioService.
 *
 * Disparado manualmente por um admin hoje (ver AdminController); a assinatura
 * já é pensada pra ganhar um `@Scheduled` no futuro sem precisar mudar nada aqui.
 */
@Service
@RequiredArgsConstructor
public class MidiaAtualizacaoService {

    private final MidiaRepository midiaRepository;
    private final MidiaListaRepository midiaListaRepository;
    private final CatalogoService catalogoService;
    private final GeneroService generoService;
    private final TemporadaSincronizacaoService temporadaSincronizacaoService;
    private final ListaEventBroker listaEventBroker;

    /**
     * Sem @Transactional no nível externo, de propósito: o loop faz chamadas
     * HTTP por mídia (buscarPorId + sincronizarNovosEpisodios), e prender uma
     * transação durante isso seguraria uma conexão do Hikari pelo lote
     * inteiro - mesmo cuidado de MidiaService.backfillDuracao().
     */
    public AtualizacaoConteudoResponseDTO atualizarConteudo() {
        List<Midia> midias = midiaRepository.findByIdExternoIsNotNull();
        int atualizados = 0;
        int comEpisodiosNovos = 0;
        List<BackfillDuracaoItemDTO> comErro = new ArrayList<>();

        for (Midia midia : midias) {
            try {
                ResultadoBuscaCatalogoDTO fresco = catalogoService.buscarPorId(midia.getOrigem(), midia.getIdExterno(), midia.getTipo());
                boolean conteudoMudou = aplicarSeMudou(midia.getId(), fresco);

                boolean episodiosNovos = midia.suportaEpisodios() && temporadaSincronizacaoService.sincronizarNovosEpisodios(midia);
                if (episodiosNovos) {
                    comEpisodiosNovos++;
                }

                if (conteudoMudou || episodiosNovos) {
                    atualizados++;
                    notificarListas(midia.getId(), episodiosNovos);
                }
            } catch (Exception e) {
                comErro.add(new BackfillDuracaoItemDTO(midia.getId(), midia.getTitulo(), e.getMessage()));
            }
        }
        return new AtualizacaoConteudoResponseDTO(midias.size(), atualizados, comEpisodiosNovos, comErro);
    }

    /**
     * Carrega a entidade de novo (não reusa a instância já em mãos): assim
     * como MidiaService.aplicarDuracaoBackfill, este método é chamado por
     * atualizarConteudo() dentro da própria classe - self-invocation não
     * passa pelo proxy do Spring, então o @Transactional abaixo não entra em
     * vigor de fato -, mas o save() explícito garante a gravação mesmo assim
     * (o repositório tem sua própria transação por baixo).
     */
    @Transactional
    boolean aplicarSeMudou(Long midiaId, ResultadoBuscaCatalogoDTO fresco) {
        return midiaRepository.findById(midiaId).map(midia -> {
            boolean mudou = false;
            if (!Objects.equals(midia.getTitulo(), fresco.titulo())) {
                midia.setTitulo(fresco.titulo());
                mudou = true;
            }
            if (!Objects.equals(midia.getTituloOriginal(), fresco.tituloOriginal())) {
                midia.setTituloOriginal(fresco.tituloOriginal());
                mudou = true;
            }
            if (!Objects.equals(midia.getSinopse(), fresco.sinopse())) {
                midia.setSinopse(fresco.sinopse());
                mudou = true;
            }
            if (!Objects.equals(midia.getCapaUrl(), fresco.capaUrl())) {
                midia.setCapaUrl(fresco.capaUrl());
                mudou = true;
            }
            if (!Objects.equals(midia.getAno(), fresco.ano())) {
                midia.setAno(fresco.ano());
                mudou = true;
            }
            if (fresco.duracaoMinutos() != null && !Objects.equals(midia.getDuracaoMinutos(), fresco.duracaoMinutos())) {
                midia.setDuracaoMinutos(fresco.duracaoMinutos());
                mudou = true;
            }
            Set<Genero> generosFrescos = generoService.resolverConhecidos(fresco.generos());
            if (!Objects.equals(midia.getGeneros(), generosFrescos)) {
                midia.setGeneros(generosFrescos);
                mudou = true;
            }
            if (mudou) {
                midia.setAtualizadoEm(LocalDateTime.now());
                midiaRepository.save(midia);
            }
            return mudou;
        }).orElse(false);
    }

    private void notificarListas(Long midiaId, boolean episodiosNovos) {
        for (MidiaLista item : midiaListaRepository.findByMidiaId(midiaId)) {
            listaEventBroker.midiaAtualizada(item.getLista().getId());
            if (episodiosNovos) {
                listaEventBroker.episodiosAtualizados(item.getLista().getId(), midiaId);
            }
        }
    }
}

package com.nossa_lista.service;

import com.nossa_lista.domain.Episodio;
import com.nossa_lista.domain.EpisodioAssistido;
import com.nossa_lista.domain.Lista;
import com.nossa_lista.domain.Midia;
import com.nossa_lista.domain.MidiaLista;
import com.nossa_lista.domain.Temporada;
import com.nossa_lista.domain.Usuario;
import com.nossa_lista.dto.BackfillDuracaoItemDTO;
import com.nossa_lista.dto.BackfillEpisodiosAssistidosResponseDTO;
import com.nossa_lista.dto.BackfillEpisodiosResponseDTO;
import com.nossa_lista.enums.OrigemMidia;
import com.nossa_lista.enums.StatusMidia;
import com.nossa_lista.enums.TipoMidia;
import com.nossa_lista.exception.RecursoNaoEncontradoException;
import com.nossa_lista.exception.RegraDeNegocioException;
import com.nossa_lista.repository.EpisodioAssistidoRepository;
import com.nossa_lista.repository.EpisodioRepository;
import com.nossa_lista.repository.MidiaListaRepository;
import com.nossa_lista.repository.MidiaRepository;
import com.nossa_lista.repository.TemporadaRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;

@Service
@RequiredArgsConstructor
public class EpisodioService {

    private final TemporadaRepository temporadaRepository;
    private final EpisodioRepository episodioRepository;
    private final EpisodioAssistidoRepository episodioAssistidoRepository;
    private final MidiaRepository midiaRepository;
    private final MidiaListaRepository midiaListaRepository;
    private final MidiaService midiaService;
    private final ListaService listaService;
    private final TemporadaSincronizacaoService temporadaSincronizacaoService;
    private final ListaEventBroker listaEventBroker;
    private final AtividadeService atividadeService;

    /**
     * Sem @Transactional de propósito: no primeiro acesso a uma mídia ainda
     * não sincronizada, aciona chamadas HTTP ao provedor (dentro de
     * TemporadaSincronizacaoService.buscarESincronizar). Se este método
     * segurasse uma transação aberta durante essas chamadas, prenderia uma
     * conexão do pool do Hikari pelo tempo inteiro - mesmo cuidado de
     * MidiaService.backfillDuracao(). Cada leitura abaixo já abre e fecha sua
     * própria transação curta.
     */
    public ResultadoListagem listar(Long midiaId, Usuario usuarioAtual) {
        MidiaLista item = midiaService.buscarComPermissao(midiaId, usuarioAtual);
        if (!item.getMidia().suportaEpisodios()) {
            return new ResultadoListagem(List.of(), Map.of());
        }
        List<Temporada> existentes = temporadaRepository.findByMidiaIdComEpisodiosOrderByNumero(midiaId);
        List<Temporada> temporadas = existentes.isEmpty()
                ? temporadaSincronizacaoService.buscarESincronizar(item.getMidia())
                : existentes;
        return new ResultadoListagem(temporadas, mapaAssistidos(item.getLista().getId(), midiaId));
    }

    @Transactional(readOnly = true)
    public int somarMinutosAssistidos(Long midiaId, Long listaId) {
        return episodioAssistidoRepository.somarMinutosAssistidos(listaId, midiaId);
    }

    @Transactional
    public ResultadoMarcacao marcar(Long midiaId, Long episodioId, boolean assistido, Usuario usuarioAtual) {
        Lista lista = listaService.buscarMinhaLista(usuarioAtual);
        // Trava a associação lista+mídia antes de ler o estado: sem isso,
        // PATCHs sobrepostos (toque repetido no mesmo episódio) leem todos o
        // estado antigo e cada um registra a mesma mudança de novo.
        midiaListaRepository.findByMidiaIdAndListaIdParaAtualizacao(midiaId, lista.getId())
                .orElseThrow(() -> new RecursoNaoEncontradoException("Mídia não encontrada."));

        MidiaLista item = midiaService.buscarComPermissao(midiaId, usuarioAtual);

        Episodio episodio = episodioRepository.findByIdComTemporadaEMidia(episodioId)
                .orElseThrow(() -> new RecursoNaoEncontradoException("Episódio não encontrado."));
        if (!episodio.getTemporada().getMidia().getId().equals(midiaId)) {
            throw new RecursoNaoEncontradoException("Episódio não encontrado.");
        }

        if (assistido) {
            if (episodioAssistidoRepository.findByListaIdAndEpisodioId(lista.getId(), episodioId).isEmpty()) {
                try {
                    episodioAssistidoRepository.save(EpisodioAssistido.builder().lista(lista).episodio(episodio).build());
                } catch (DataIntegrityViolationException ignored) {
                    // Dois toques concorrentes no mesmo episódio - UNIQUE(lista_id,
                    // episodio_id) já garante que só um vingou; o efeito final é o mesmo.
                }
            }
        } else {
            episodioAssistidoRepository.findByListaIdAndEpisodioId(lista.getId(), episodioId)
                    .ifPresent(episodioAssistidoRepository::delete);
        }

        LocalDateTime dataAssistidoFinal = episodioAssistidoRepository.findByListaIdAndEpisodioId(lista.getId(), episodioId)
                .map(EpisodioAssistido::getDataAssistido)
                .orElse(null);

        aplicarStatusDerivado(item, usuarioAtual);
        listaEventBroker.midiaAtualizada(lista.getId());
        listaEventBroker.episodiosAtualizados(lista.getId(), midiaId);
        return new ResultadoMarcacao(episodio, item, dataAssistidoFinal);
    }

    @Transactional
    public MidiaLista marcarTodos(Long midiaId, boolean incluirEspeciais, Usuario usuarioAtual) {
        Lista lista = listaService.buscarMinhaLista(usuarioAtual);
        midiaListaRepository.findByMidiaIdAndListaIdParaAtualizacao(midiaId, lista.getId())
                .orElseThrow(() -> new RecursoNaoEncontradoException("Mídia não encontrada."));

        MidiaLista item = midiaService.buscarComPermissao(midiaId, usuarioAtual);
        List<Episodio> episodios = incluirEspeciais
                ? episodioRepository.findByMidiaId(midiaId)
                : episodioRepository.findByMidiaIdSemEspeciais(midiaId);
        if (episodios.isEmpty()) {
            throw new RegraDeNegocioException("Esta mídia não tem episódios para marcar.");
        }

        Set<Long> jaAssistidosIds = idsAssistidos(lista.getId(), midiaId);
        LocalDateTime agora = LocalDateTime.now();
        List<EpisodioAssistido> novos = episodios.stream()
                .filter(e -> !jaAssistidosIds.contains(e.getId()))
                .map(e -> EpisodioAssistido.builder().lista(lista).episodio(e).dataAssistido(agora).build())
                .toList();
        episodioAssistidoRepository.saveAll(novos);

        aplicarStatusDerivado(item, usuarioAtual);
        listaEventBroker.midiaAtualizada(lista.getId());
        listaEventBroker.episodiosAtualizados(lista.getId(), midiaId);
        return item;
    }

    /**
     * Marca ou desmarca de uma vez todos os episódios de UMA temporada (não
     * da mídia inteira - ver marcarTodos) - usado pelo botão de "temporada
     * completa" no card de cada temporada. Especiais entram normalmente
     * aqui: diferente de marcarTodos (mídia inteira, onde especiais são
     * opcionais), aqui a pessoa já escolheu explicitamente marcar/desmarcar
     * aquela temporada específica, especial ou não.
     */
    @Transactional
    public MidiaLista marcarTemporada(Long midiaId, Long temporadaId, boolean assistido, Usuario usuarioAtual) {
        Lista lista = listaService.buscarMinhaLista(usuarioAtual);
        midiaListaRepository.findByMidiaIdAndListaIdParaAtualizacao(midiaId, lista.getId())
                .orElseThrow(() -> new RecursoNaoEncontradoException("Mídia não encontrada."));

        MidiaLista item = midiaService.buscarComPermissao(midiaId, usuarioAtual);

        Temporada temporada = temporadaRepository.findByIdComEpisodiosEMidia(temporadaId)
                .orElseThrow(() -> new RecursoNaoEncontradoException("Temporada não encontrada."));
        if (!temporada.getMidia().getId().equals(midiaId)) {
            throw new RecursoNaoEncontradoException("Temporada não encontrada.");
        }
        List<Episodio> episodios = temporada.getEpisodios();
        if (episodios.isEmpty()) {
            throw new RegraDeNegocioException("Esta temporada não tem episódios para marcar.");
        }

        if (assistido) {
            Set<Long> jaAssistidosIds = idsAssistidos(lista.getId(), midiaId);
            LocalDateTime agora = LocalDateTime.now();
            List<EpisodioAssistido> novos = episodios.stream()
                    .filter(e -> !jaAssistidosIds.contains(e.getId()))
                    .map(e -> EpisodioAssistido.builder().lista(lista).episodio(e).dataAssistido(agora).build())
                    .toList();
            episodioAssistidoRepository.saveAll(novos);
        } else {
            Set<Long> idsEpisodiosTemporada = episodios.stream().map(Episodio::getId).collect(Collectors.toSet());
            List<EpisodioAssistido> paraRemover = episodioAssistidoRepository.findByListaIdAndMidiaId(lista.getId(), midiaId).stream()
                    .filter(ea -> idsEpisodiosTemporada.contains(ea.getEpisodio().getId()))
                    .toList();
            episodioAssistidoRepository.deleteAll(paraRemover);
        }

        aplicarStatusDerivado(item, usuarioAtual);
        listaEventBroker.midiaAtualizada(lista.getId());
        listaEventBroker.episodiosAtualizados(lista.getId(), midiaId);
        return item;
    }

    private Map<Long, LocalDateTime> mapaAssistidos(Long listaId, Long midiaId) {
        return episodioAssistidoRepository.findByListaIdAndMidiaId(listaId, midiaId).stream()
                .collect(Collectors.toMap(ea -> ea.getEpisodio().getId(), EpisodioAssistido::getDataAssistido));
    }

    private Set<Long> idsAssistidos(Long listaId, Long midiaId) {
        return episodioAssistidoRepository.findByListaIdAndMidiaId(listaId, midiaId).stream()
                .map(ea -> ea.getEpisodio().getId())
                .collect(Collectors.toSet());
    }

    /**
     * Fonte de verdade: status deriva de quantos episódios a LISTA (não a
     * mídia - ela é compartilhada) marcou vs o total de episódios da mídia.
     * Especiais (temporada.numero == 0 - ver Temporada) ficam de fora dessa
     * conta: continuam marcáveis individualmente, mas não são pré-requisito
     * pra ASSISTIDO - só as temporadas regulares são.
     * assistidos==total -> ASSISTIDO. assistidos>0 && status atual !=
     * ASSISTINDO -> ASSISTINDO (cobre tanto "1º episódio marcado, vindo de
     * FILA/DESISTIDO" quanto "desmarcar um episódio de série ASSISTIDO, que
     * volta pra ASSISTINDO"). assistidos==0 nunca regride sozinho pra FILA -
     * deliberado, não uma omissão.
     */
    private void aplicarStatusDerivado(MidiaLista item, Usuario usuarioAtual) {
        List<Episodio> episodiosRegulares = episodioRepository.findByMidiaIdSemEspeciais(item.getMidia().getId());
        int total = episodiosRegulares.size();
        if (total == 0) {
            return;
        }
        Set<Long> idsRegulares = episodiosRegulares.stream().map(Episodio::getId).collect(Collectors.toSet());
        long assistidos = idsAssistidos(item.getLista().getId(), item.getMidia().getId()).stream()
                .filter(idsRegulares::contains)
                .count();
        StatusMidia statusAtual = item.getStatus();
        StatusMidia novoStatus = statusAtual;

        if (assistidos == total) {
            novoStatus = StatusMidia.ASSISTIDO;
        } else if (assistidos > 0 && statusAtual != StatusMidia.ASSISTINDO) {
            novoStatus = StatusMidia.ASSISTINDO;
        }

        if (novoStatus == statusAtual) {
            return;
        }
        item.setStatus(novoStatus);
        item.setDataAssistido(novoStatus == StatusMidia.ASSISTIDO ? LocalDateTime.now() : null);
        midiaListaRepository.save(item);
        atividadeService.statusAlterado(item.getLista(), item.getMidia(), novoStatus, usuarioAtual);
    }

    // ---- Backfill administrativo (ver AdminController) ----

    /**
     * Varre mídias de todo o catálogo compartilhado, igual MidiaService.backfillDuracao()
     * - por isso não passa por buscarComPermissao. Sem @Transactional no nível
     * externo, de propósito: o loop faz chamadas HTTP por mídia (via
     * TemporadaSincronizacaoService), e prender uma transação durante isso
     * seguraria uma conexão do Hikari pelo lote inteiro.
     *
     * Uma mídia compartilhada pode ter N listas associadas (MidiaLista), cada
     * uma com seu próprio status/dataAssistido - diferente de antes (1 mídia =
     * 1 lista = 1 data de referência), agora itera todas as listas da mídia e
     * marca "tudo assistido" só nas que já estavam ASSISTIDO, cada uma com a
     * sua própria data de referência.
     */
    public BackfillEpisodiosResponseDTO backfillEpisodios() {
        List<Midia> pendentes = midiaRepository.findSeriesEAnimesNaoManuaisSemTemporadas(TipoMidia.FILME, OrigemMidia.MANUAL);
        int sincronizados = 0;
        int marcadosComoAssistido = 0;
        List<BackfillDuracaoItemDTO> semEpisodios = new ArrayList<>();
        List<BackfillDuracaoItemDTO> comErro = new ArrayList<>();

        for (Midia midia : pendentes) {
            try {
                List<Temporada> temporadas = temporadaSincronizacaoService.buscarESincronizar(midia);
                if (temporadas.isEmpty()) {
                    semEpisodios.add(new BackfillDuracaoItemDTO(midia.getId(), midia.getTitulo(), "Provedor não retornou episódios para este título."));
                    continue;
                }
                sincronizados++;
                for (MidiaLista item : midiaListaRepository.findByMidiaId(midia.getId())) {
                    if (item.getStatus() == StatusMidia.ASSISTIDO) {
                        LocalDateTime referencia = item.getDataAssistido() != null ? item.getDataAssistido() : item.getCriadoEm();
                        // sem especiais, mesma regra de aplicarStatusDerivado - não são
                        // pré-requisito, então o backfill também não os marca de ofício.
                        marcarTodosParaBackfill(item.getLista(), midia.getId(), referencia, false);
                        marcadosComoAssistido++;
                    }
                }
            } catch (Exception e) {
                comErro.add(new BackfillDuracaoItemDTO(midia.getId(), midia.getTitulo(), e.getMessage()));
            }
        }
        return new BackfillEpisodiosResponseDTO(pendentes.size(), sincronizados, marcadosComoAssistido, semEpisodios, comErro);
    }

    /**
     * Marca tudo como assistido pra uma lista específica, sem checar
     * permissão nem derivar status (a lista já está ASSISTIDO - é a
     * pré-condição de quem chama) - só usado pelos dois backfills abaixo.
     * Mesmo cuidado de MidiaService.aplicarDuracaoBackfill: self-invocation
     * não passa pelo proxy do Spring, @Transactional não entra em vigor de
     * fato - saveAll() explícito garante a gravação mesmo assim.
     */
    @Transactional
    public void marcarTodosParaBackfill(Lista lista, Long midiaId, LocalDateTime dataReferencia, boolean incluirEspeciais) {
        List<Episodio> episodios = incluirEspeciais
                ? episodioRepository.findByMidiaId(midiaId)
                : episodioRepository.findByMidiaIdSemEspeciais(midiaId);
        Set<Long> jaAssistidosIds = idsAssistidos(lista.getId(), midiaId);
        List<EpisodioAssistido> novos = episodios.stream()
                .filter(e -> !jaAssistidosIds.contains(e.getId()))
                .map(e -> EpisodioAssistido.builder().lista(lista).episodio(e).dataAssistido(dataReferencia).build())
                .toList();
        episodioAssistidoRepository.saveAll(novos);
    }

    /**
     * Pra listas com status ASSISTIDO cuja contagem de episódios regulares
     * assistidos ainda não cobre o total - "ficaram só com a tag, sem os
     * episódios marcados" (ex: mídia com idExterno nulo até rodar
     * MidiaService.backfillOrigemPerdida, sem como sincronizar episódio
     * nenhum até então) - sem isso, minutosEpisodiosAssistidos (e o tempo
     * assistido mostrado no perfil) ficava menor que o real. Sincroniza
     * temporadas se ainda não tiver nenhuma e marca os episódios regulares
     * que faltam, usando a dataAssistido da lista (ou criadoEm, se não
     * tiver) como referência. Especiais ficam de fora de propósito, mesmo
     * espírito de aplicarStatusDerivado - só os regulares entram na conta.
     *
     * Mesmo cuidado de backfillEpisodios: sem @Transactional no nível
     * externo, por causa das chamadas HTTP de sincronização dentro do loop.
     */
    public BackfillEpisodiosAssistidosResponseDTO backfillEpisodiosAssistidos() {
        List<MidiaLista> candidatas = midiaListaRepository.findByStatusComMidia(StatusMidia.ASSISTIDO);
        int elegiveis = 0;
        int completadas = 0;
        List<BackfillDuracaoItemDTO> semEpisodios = new ArrayList<>();
        List<BackfillDuracaoItemDTO> comErro = new ArrayList<>();

        for (MidiaLista item : candidatas) {
            Midia midia = item.getMidia();
            if (!midia.suportaEpisodios()) {
                continue;
            }
            elegiveis++;
            try {
                List<Temporada> temporadas = temporadaRepository.findByMidiaIdComEpisodiosOrderByNumero(midia.getId());
                if (temporadas.isEmpty()) {
                    temporadas = temporadaSincronizacaoService.buscarESincronizar(midia);
                }
                if (temporadas.isEmpty()) {
                    semEpisodios.add(new BackfillDuracaoItemDTO(midia.getId(), midia.getTitulo(), "Provedor não retornou episódios para este título."));
                    continue;
                }

                List<Episodio> regulares = episodioRepository.findByMidiaIdSemEspeciais(midia.getId());
                Set<Long> jaAssistidosIds = idsAssistidos(item.getLista().getId(), midia.getId());
                boolean faltaAlgum = regulares.stream().anyMatch(e -> !jaAssistidosIds.contains(e.getId()));
                if (faltaAlgum) {
                    LocalDateTime referencia = item.getDataAssistido() != null ? item.getDataAssistido() : item.getCriadoEm();
                    marcarTodosParaBackfill(item.getLista(), midia.getId(), referencia, false);
                    completadas++;
                }
            } catch (Exception e) {
                comErro.add(new BackfillDuracaoItemDTO(midia.getId(), midia.getTitulo(), e.getMessage()));
            }
        }
        return new BackfillEpisodiosAssistidosResponseDTO(candidatas.size(), elegiveis, completadas, semEpisodios, comErro);
    }

    public record ResultadoListagem(List<Temporada> temporadas, Map<Long, LocalDateTime> assistidos) {
    }

    public record ResultadoMarcacao(Episodio episodio, MidiaLista item, LocalDateTime dataAssistido) {
    }
}

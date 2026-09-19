package com.nossa_lista.service;

import com.nossa_lista.domain.Episodio;
import com.nossa_lista.domain.Midia;
import com.nossa_lista.domain.Temporada;
import com.nossa_lista.domain.Usuario;
import com.nossa_lista.dto.BackfillDuracaoItemDTO;
import com.nossa_lista.dto.BackfillEpisodiosResponseDTO;
import com.nossa_lista.enums.OrigemMidia;
import com.nossa_lista.enums.StatusMidia;
import com.nossa_lista.enums.TipoMidia;
import com.nossa_lista.exception.RecursoNaoEncontradoException;
import com.nossa_lista.exception.RegraDeNegocioException;
import com.nossa_lista.repository.EpisodioRepository;
import com.nossa_lista.repository.MidiaRepository;
import com.nossa_lista.repository.TemporadaRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;

@Service
@RequiredArgsConstructor
public class EpisodioService {

    private final TemporadaRepository temporadaRepository;
    private final EpisodioRepository episodioRepository;
    private final MidiaRepository midiaRepository;
    private final MidiaService midiaService;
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
    public List<Temporada> listar(Long midiaId, Usuario usuarioAtual) {
        Midia midia = midiaService.buscarComPermissao(midiaId, usuarioAtual);
        if (!midia.suportaEpisodios()) {
            return List.of();
        }
        List<Temporada> existentes = temporadaRepository.findByMidiaIdComEpisodiosOrderByNumero(midiaId);
        return existentes.isEmpty() ? temporadaSincronizacaoService.buscarESincronizar(midia) : existentes;
    }

    @Transactional(readOnly = true)
    public int somarMinutosAssistidos(Long midiaId) {
        return episodioRepository.somarMinutosAssistidos(midiaId);
    }

    @Transactional
    public ResultadoMarcacao marcar(Long midiaId, Long episodioId, boolean assistido, Usuario usuarioAtual) {
        midiaRepository.findByIdParaAtualizacao(midiaId) // mesma trava de duplo-toque de MidiaService.atualizarStatus
                .orElseThrow(() -> new RecursoNaoEncontradoException("Mídia não encontrada."));

        Midia midia = midiaService.buscarComPermissao(midiaId, usuarioAtual);

        Episodio episodio = episodioRepository.findByIdComTemporadaEMidia(episodioId)
                .orElseThrow(() -> new RecursoNaoEncontradoException("Episódio não encontrado."));
        if (!episodio.getTemporada().getMidia().getId().equals(midiaId)) {
            throw new RecursoNaoEncontradoException("Episódio não encontrado.");
        }

        episodio.setAssistido(assistido);
        episodio.setDataAssistido(assistido ? LocalDateTime.now() : null);
        episodioRepository.save(episodio);

        aplicarStatusDerivado(midia, episodioRepository.findByMidiaId(midiaId), usuarioAtual);
        listaEventBroker.midiaAtualizada(midia.getLista().getId());
        listaEventBroker.episodiosAtualizados(midia.getLista().getId(), midiaId);
        return new ResultadoMarcacao(episodio, midia);
    }

    @Transactional
    public Midia marcarTodos(Long midiaId, Usuario usuarioAtual) {
        midiaRepository.findByIdParaAtualizacao(midiaId)
                .orElseThrow(() -> new RecursoNaoEncontradoException("Mídia não encontrada."));

        Midia midia = midiaService.buscarComPermissao(midiaId, usuarioAtual);
        List<Episodio> episodios = episodioRepository.findByMidiaId(midiaId);
        if (episodios.isEmpty()) {
            throw new RegraDeNegocioException("Esta mídia não tem episódios para marcar.");
        }

        LocalDateTime agora = LocalDateTime.now();
        episodios.forEach(e -> {
            e.setAssistido(true);
            e.setDataAssistido(agora);
        });
        episodioRepository.saveAll(episodios);

        aplicarStatusDerivado(midia, episodios, usuarioAtual);
        listaEventBroker.midiaAtualizada(midia.getLista().getId());
        listaEventBroker.episodiosAtualizados(midia.getLista().getId(), midiaId);
        return midia;
    }

    /**
     * Fonte de verdade: status deriva de quantos episódios estão marcados vs
     * total. assistidos==total -> ASSISTIDO. assistidos>0 && status atual !=
     * ASSISTINDO -> ASSISTINDO (cobre tanto "1º episódio marcado, vindo de
     * FILA/DESISTIDO" quanto "desmarcar um episódio de série ASSISTIDO, que
     * volta pra ASSISTINDO"). assistidos==0 nunca regride sozinho pra FILA -
     * deliberado, não uma omissão.
     */
    private void aplicarStatusDerivado(Midia midia, List<Episodio> episodios, Usuario usuarioAtual) {
        int total = episodios.size();
        if (total == 0) {
            return;
        }
        long assistidos = episodios.stream().filter(Episodio::isAssistido).count();
        StatusMidia statusAtual = midia.getStatus();
        StatusMidia novoStatus = statusAtual;

        if (assistidos == total) {
            novoStatus = StatusMidia.ASSISTIDO;
        } else if (assistidos > 0 && statusAtual != StatusMidia.ASSISTINDO) {
            novoStatus = StatusMidia.ASSISTINDO;
        }

        if (novoStatus == statusAtual) {
            return;
        }
        midia.setStatus(novoStatus);
        midia.setDataAssistido(novoStatus == StatusMidia.ASSISTIDO ? LocalDateTime.now() : null);
        midiaRepository.save(midia);
        atividadeService.statusAlterado(midia, novoStatus, usuarioAtual);
    }

    // ---- Backfill administrativo (ver AdminController) ----

    /**
     * Varre mídias de TODAS as listas, igual MidiaService.backfillDuracao() -
     * por isso não passa por buscarComPermissao. Sem @Transactional no nível
     * externo, de propósito: o loop faz chamadas HTTP por mídia (via
     * TemporadaSincronizacaoService), e prender uma transação durante isso
     * seguraria uma conexão do Hikari pelo lote inteiro.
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
                if (midia.getStatus() == StatusMidia.ASSISTIDO) {
                    LocalDateTime referencia = midia.getDataAssistido() != null ? midia.getDataAssistido() : midia.getCriadoEm();
                    marcarTodosParaBackfill(midia.getId(), referencia);
                    marcadosComoAssistido++;
                }
            } catch (Exception e) {
                comErro.add(new BackfillDuracaoItemDTO(midia.getId(), midia.getTitulo(), e.getMessage()));
            }
        }
        return new BackfillEpisodiosResponseDTO(pendentes.size(), sincronizados, marcadosComoAssistido, semEpisodios, comErro);
    }

    /**
     * Marca tudo como assistido sem checar permissão de lista nem derivar
     * status (a mídia já está ASSISTIDO - é a pré-condição do backfill) - só
     * usado aqui. Mesmo cuidado de MidiaService.aplicarDuracaoBackfill:
     * backfillEpisodios() chama este método dentro da própria classe
     * (self-invocation não passa pelo proxy do Spring, @Transactional não
     * entra em vigor de fato) - saveAll() explícito garante a gravação mesmo assim.
     */
    @Transactional
    public void marcarTodosParaBackfill(Long midiaId, LocalDateTime dataReferencia) {
        List<Episodio> episodios = episodioRepository.findByMidiaId(midiaId);
        episodios.forEach(e -> {
            e.setAssistido(true);
            e.setDataAssistido(dataReferencia);
        });
        episodioRepository.saveAll(episodios);
    }

    public record ResultadoMarcacao(Episodio episodio, Midia midia) {
    }
}

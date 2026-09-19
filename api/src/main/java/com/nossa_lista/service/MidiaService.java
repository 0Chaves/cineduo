package com.nossa_lista.service;

import com.nossa_lista.domain.Lista;
import com.nossa_lista.domain.Midia;
import com.nossa_lista.domain.Nota;
import com.nossa_lista.domain.Usuario;
import com.nossa_lista.dto.BackfillDuracaoItemDTO;
import com.nossa_lista.dto.BackfillDuracaoResponseDTO;
import com.nossa_lista.dto.MidiaEscolhaRequestDTO;
import com.nossa_lista.dto.MidiaManualRequestDTO;
import com.nossa_lista.dto.ResultadoBuscaCatalogoDTO;
import com.nossa_lista.enums.OrigemMidia;
import com.nossa_lista.enums.StatusMidia;
import com.nossa_lista.exception.RecursoNaoEncontradoException;
import com.nossa_lista.exception.RegraDeNegocioException;
import com.nossa_lista.repository.MidiaRepository;
import com.nossa_lista.repository.NotaRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;

@Service
@RequiredArgsConstructor
public class MidiaService {

    private final MidiaRepository midiaRepository;
    private final NotaRepository notaRepository;
    private final ListaService listaService;
    private final CatalogoService catalogoService;
    private final ListaEventBroker listaEventBroker;
    private final AtividadeService atividadeService;

    @Transactional(readOnly = true)
    public List<Midia> listarDaMinhaLista(StatusMidia filtro, Usuario usuarioAtual) {
        Lista lista = listaService.buscarMinhaLista(usuarioAtual);
        return filtro != null
                ? midiaRepository.findByListaIdAndStatusComAdicionadoPorOrderByCriadoEmDesc(lista.getId(), filtro)
                : midiaRepository.findByListaIdComAdicionadoPorOrderByCriadoEmDesc(lista.getId());
    }

    @Transactional(readOnly = true)
    public List<Nota> listarNotas(Long midiaId) {
        return notaRepository.findByMidiaId(midiaId);
    }

    /**
     * Ponto de entrada compartilhado por MidiaService/NotaService/ComentarioService:
     * garante que a mídia existe (404) e que o usuário é membro da lista dona dela (403).
     */
    @Transactional(readOnly = true)
    public Midia buscarComPermissao(Long midiaId, Usuario usuarioAtual) {
        Midia midia = midiaRepository.findByIdComAdicionadoPor(midiaId)
                .orElseThrow(() -> new RecursoNaoEncontradoException("Mídia não encontrada."));
        listaService.verificarMembro(midia.getLista().getId(), usuarioAtual.getId());
        return midia;
    }

    @Transactional
    public Midia adicionarExterno(MidiaEscolhaRequestDTO dto, Usuario usuarioAtual) {
        Lista lista = listaService.buscarMinhaLista(usuarioAtual);

        if (midiaRepository.existsByListaIdAndOrigemAndIdExterno(lista.getId(), dto.origem(), dto.idExterno())) {
            throw new RegraDeNegocioException("Este título já foi adicionado à lista.");
        }

        ResultadoBuscaCatalogoDTO resultado = catalogoService.buscarPorId(dto.origem(), dto.idExterno(), dto.tipo());

        Midia midia = Midia.builder()
                .lista(lista)
                .tipo(resultado.tipo())
                .titulo(resultado.titulo())
                .tituloOriginal(resultado.tituloOriginal())
                .sinopse(resultado.sinopse())
                .capaUrl(resultado.capaUrl())
                .ano(resultado.ano())
                .duracaoMinutos(resultado.duracaoMinutos())
                .origem(resultado.origem())
                .idExterno(resultado.idExterno())
                .adicionadoPor(usuarioAtual)
                .build();

        midia = midiaRepository.save(midia);
        listaEventBroker.midiaAtualizada(lista.getId());
        atividadeService.midiaAdicionada(midia, usuarioAtual);
        return midia;
    }

    @Transactional
    public Midia adicionarManual(MidiaManualRequestDTO dto, Usuario usuarioAtual) {
        Lista lista = listaService.buscarMinhaLista(usuarioAtual);

        Midia midia = Midia.builder()
                .lista(lista)
                .tipo(dto.tipo())
                .titulo(dto.titulo())
                .tituloOriginal(dto.tituloOriginal())
                .sinopse(dto.sinopse())
                .capaUrl(dto.capaUrl())
                .ano(dto.ano())
                .duracaoMinutos(dto.duracaoMinutos())
                .origem(OrigemMidia.MANUAL)
                .adicionadoPor(usuarioAtual)
                .build();

        midia = midiaRepository.save(midia);
        listaEventBroker.midiaAtualizada(lista.getId());
        atividadeService.midiaAdicionada(midia, usuarioAtual);
        return midia;
    }

    @Transactional
    public Midia atualizarStatus(Long midiaId, StatusMidia novoStatus, LocalDateTime dataAssistidoInformada, Usuario usuarioAtual) {
        if (dataAssistidoInformada != null && dataAssistidoInformada.isAfter(LocalDateTime.now())) {
            throw new RegraDeNegocioException("A data assistida não pode ser no futuro.");
        }

        // Trava a linha antes de ler o status: sem isso, PATCHs sobrepostos
        // (toque repetido no mesmo botão) leem todos o status antigo e cada um
        // registra a mesma mudança de novo no feed de atividades.
        midiaRepository.findByIdParaAtualizacao(midiaId)
                .orElseThrow(() -> new RecursoNaoEncontradoException("Mídia não encontrada."));

        Midia midia = buscarComPermissao(midiaId, usuarioAtual);

        // Mídia com tracking de episódio não pode pular direto pra ASSISTIDO
        // por aqui - os episódios são a fonte de verdade desse status (ver
        // EpisodioService.marcarTodos). O app nunca deveria de fato disparar
        // isso (intercepta o clique em "Assistido" antes), mas protege a API
        // contra um cliente que pule essa etapa.
        if (novoStatus == StatusMidia.ASSISTIDO && midia.suportaEpisodios() && midia.getStatus() != StatusMidia.ASSISTIDO) {
            throw new RegraDeNegocioException("Esta mídia tem episódios: marque-os como assistidos para concluir.");
        }

        boolean statusMudou = midia.getStatus() != novoStatus;
        midia.setStatus(novoStatus);
        if (novoStatus == StatusMidia.ASSISTIDO) {
            midia.setDataAssistido(dataAssistidoInformada != null ? dataAssistidoInformada : LocalDateTime.now());
        } else {
            midia.setDataAssistido(null);
        }
        midia = midiaRepository.save(midia);
        listaEventBroker.midiaAtualizada(midia.getLista().getId());
        if (statusMudou) {
            atividadeService.statusAlterado(midia, novoStatus, usuarioAtual);
        }
        return midia;
    }

    @Transactional
    public void remover(Long midiaId, Usuario usuarioAtual) {
        Midia midia = buscarComPermissao(midiaId, usuarioAtual);
        Long listaId = midia.getLista().getId();
        atividadeService.midiaRemovida(midia, usuarioAtual);
        midiaRepository.delete(midia);
        listaEventBroker.midiaAtualizada(listaId);
    }

    /**
     * Preenche duracaoMinutos das mídias importadas (TMDB/OMDb/AniList) que
     * ficaram sem esse dado por terem sido adicionadas antes do campo existir.
     * Uso único, disparado manualmente por um admin (ver AdminController) -
     * não tem relação com nenhuma lista específica, por isso varre o banco
     * inteiro em vez de operar sobre "a minha lista" como o resto da classe.
     *
     * Cada mídia é buscada no provedor e gravada em sua própria transação
     * curta (aplicarDuracaoBackfill): como são muitas chamadas HTTP externas
     * em sequência, mantê-las fora de uma transação só evita prender uma
     * conexão do pool do Hikari pelo tempo inteiro do lote.
     */
    public BackfillDuracaoResponseDTO backfillDuracao() {
        List<Midia> pendentes = midiaRepository.findByDuracaoMinutosIsNullAndOrigemNotAndIdExternoIsNotNull(OrigemMidia.MANUAL);
        int atualizados = 0;
        List<BackfillDuracaoItemDTO> semDuracao = new ArrayList<>();
        List<BackfillDuracaoItemDTO> comErro = new ArrayList<>();

        for (Midia midia : pendentes) {
            try {
                ResultadoBuscaCatalogoDTO resultado = catalogoService.buscarPorId(midia.getOrigem(), midia.getIdExterno(), midia.getTipo());
                if (resultado.duracaoMinutos() != null) {
                    aplicarDuracaoBackfill(midia.getId(), resultado.duracaoMinutos());
                    atualizados++;
                } else {
                    semDuracao.add(new BackfillDuracaoItemDTO(midia.getId(), midia.getTitulo(), "Provedor não informou duração para este título."));
                }
            } catch (Exception e) {
                comErro.add(new BackfillDuracaoItemDTO(midia.getId(), midia.getTitulo(), e.getMessage()));
            }
        }

        return new BackfillDuracaoResponseDTO(pendentes.size(), atualizados, semDuracao, comErro);
    }

    /**
     * Só grava duracaoMinutos: carrega a entidade já existente, altera um
     * único campo e salva - status, dataAssistido, adicionadoPor e criadoEm
     * saem exatamente como estavam. O save() explícito é obrigatório aqui (não
     * basta contar com dirty checking): este método é chamado por
     * backfillDuracao() dentro da própria classe, e essa auto-invocação não
     * passa pelo proxy do Spring, então o @Transactional abaixo não entra em
     * vigor - sem o save(), findById() devolve a entidade já detached (a
     * transação interna dele fecha antes do setDuracaoMinutos rodar) e a
     * alteração nunca chegaria a ser persistida.
     */
    @Transactional
    public void aplicarDuracaoBackfill(Long midiaId, int duracaoMinutos) {
        midiaRepository.findById(midiaId).ifPresent(midia -> {
            midia.setDuracaoMinutos(duracaoMinutos);
            midiaRepository.save(midia);
        });
    }
}

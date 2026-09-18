package com.nossa_lista.service;

import com.nossa_lista.domain.Lista;
import com.nossa_lista.domain.Midia;
import com.nossa_lista.domain.Nota;
import com.nossa_lista.domain.Usuario;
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
}

package com.nossa_lista.service;

import com.nossa_lista.domain.Atividade;
import com.nossa_lista.domain.Lista;
import com.nossa_lista.domain.Midia;
import com.nossa_lista.domain.Usuario;
import com.nossa_lista.enums.StatusMidia;
import com.nossa_lista.enums.TipoAtividade;
import com.nossa_lista.repository.AtividadeRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

/**
 * Registra o histórico de ações da lista (feed da aba "Atividades") e avisa
 * os membros conectados via SSE. Chamado por MidiaService/ComentarioService
 * no mesmo ponto em que hoje avisam o ListaEventBroker sobre a mudança.
 */
@Service
@RequiredArgsConstructor
public class AtividadeService {

    private final AtividadeRepository atividadeRepository;
    private final ListaService listaService;
    private final ListaEventBroker listaEventBroker;

    @Transactional(readOnly = true)
    public List<Atividade> listar(Usuario usuarioAtual) {
        Lista lista = listaService.buscarMinhaLista(usuarioAtual);
        return atividadeRepository.findByListaIdComUsuarioOrderByCriadoEmDesc(lista.getId());
    }

    // Recebem Lista explícita porque Midia é compartilhada entre listas agora
    // (ver MidiaLista) - não tem mais um "midia.getLista()" único pra ler.

    @Transactional
    public void midiaAdicionada(Lista lista, Midia midia, Usuario usuarioAtual) {
        salvar(lista, usuarioAtual, TipoAtividade.MIDIA_ADICIONADA, midia.getTitulo(), midia.getId(), null, null);
    }

    @Transactional
    public void statusAlterado(Lista lista, Midia midia, StatusMidia novoStatus, Usuario usuarioAtual) {
        salvar(lista, usuarioAtual, TipoAtividade.MIDIA_STATUS_ALTERADA, midia.getTitulo(), midia.getId(), null, novoStatus);
    }

    @Transactional
    public void midiaRemovida(Lista lista, Midia midia, Usuario usuarioAtual) {
        // midiaId fica nulo de propósito - a mídia não existe mais pra abrir.
        salvar(lista, usuarioAtual, TipoAtividade.MIDIA_REMOVIDA, midia.getTitulo(), null, null, null);
    }

    @Transactional
    public void comentarioAdicionado(Lista lista, Midia midia, String texto, Usuario usuarioAtual) {
        salvar(lista, usuarioAtual, TipoAtividade.COMENTARIO_ADICIONADO, midia.getTitulo(), midia.getId(), texto, null);
    }

    private void salvar(
            Lista lista, Usuario usuario, TipoAtividade tipo, String midiaTitulo, Long midiaId, String comentarioTexto, StatusMidia statusNovo) {
        Atividade atividade = Atividade.builder()
                .lista(lista)
                .usuario(usuario)
                .tipo(tipo)
                .midiaTitulo(midiaTitulo)
                .midiaId(midiaId)
                .comentarioTexto(comentarioTexto)
                .statusNovo(statusNovo)
                .build();
        atividadeRepository.save(atividade);
        listaEventBroker.atividadeCriada(lista.getId());
    }
}

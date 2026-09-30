package com.nossa_lista.service;

import com.nossa_lista.domain.Comentario;
import com.nossa_lista.domain.Midia;
import com.nossa_lista.domain.MidiaLista;
import com.nossa_lista.domain.Usuario;
import com.nossa_lista.exception.RecursoNaoEncontradoException;
import com.nossa_lista.repository.ComentarioRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
@RequiredArgsConstructor
public class ComentarioService {

    private final ComentarioRepository comentarioRepository;
    private final MidiaService midiaService;
    private final ListaEventBroker listaEventBroker;
    private final AtividadeService atividadeService;

    @Transactional(readOnly = true)
    public List<Comentario> listar(Long midiaId, Usuario usuarioAtual) {
        MidiaLista item = midiaService.buscarComPermissao(midiaId, usuarioAtual);
        return comentarioRepository.findByMidiaIdAndListaIdOrderByCriadoEmAsc(midiaId, item.getLista().getId());
    }

    @Transactional
    public Comentario adicionar(Long midiaId, String texto, Usuario usuarioAtual) {
        MidiaLista item = midiaService.buscarComPermissao(midiaId, usuarioAtual);
        Midia midia = item.getMidia();

        Comentario comentario = Comentario.builder()
                .midia(midia)
                .usuario(usuarioAtual)
                .texto(texto)
                .build();

        comentario = comentarioRepository.save(comentario);
        listaEventBroker.comentarioAtualizado(item.getLista().getId(), midiaId);
        atividadeService.comentarioAdicionado(item.getLista(), midia, texto, usuarioAtual);
        return comentario;
    }

    @Transactional
    public void remover(Long midiaId, Long comentarioId, Usuario usuarioAtual) {
        MidiaLista item = midiaService.buscarComPermissao(midiaId, usuarioAtual);

        Comentario comentario = comentarioRepository.findById(comentarioId)
                .orElseThrow(() -> new RecursoNaoEncontradoException("Comentário não encontrado."));

        if (!comentario.getUsuario().getId().equals(usuarioAtual.getId())) {
            throw new AccessDeniedException("Você só pode remover seus próprios comentários.");
        }

        comentarioRepository.delete(comentario);
        listaEventBroker.comentarioAtualizado(item.getLista().getId(), midiaId);
    }
}

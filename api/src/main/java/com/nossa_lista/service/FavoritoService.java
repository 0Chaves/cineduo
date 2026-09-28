package com.nossa_lista.service;

import com.nossa_lista.domain.Favorito;
import com.nossa_lista.domain.MidiaLista;
import com.nossa_lista.domain.Usuario;
import com.nossa_lista.enums.StatusMidia;
import com.nossa_lista.exception.RecursoNaoEncontradoException;
import com.nossa_lista.exception.RegraDeNegocioException;
import com.nossa_lista.repository.FavoritoRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

/**
 * Mídias que cada usuário marca como favoritas (carrosséis "Filmes/Séries/
 * Animes favoritos" da tela de perfil) - exclusivo de quem marcou, não é
 * visível pro resto da lista. Só é possível favoritar mídia já assistida.
 */
@Service
@RequiredArgsConstructor
public class FavoritoService {

    private final FavoritoRepository favoritoRepository;
    private final MidiaService midiaService;

    @Transactional(readOnly = true)
    public List<Favorito> listar(Usuario usuarioAtual) {
        return favoritoRepository.findByUsuarioIdOrderByCriadoEmAsc(usuarioAtual.getId());
    }

    @Transactional
    public Favorito adicionar(Long midiaId, Usuario usuarioAtual) {
        // buscarComPermissao garante 404 se a mídia não existir e 403 se a
        // lista de quem chamou não tiver essa mídia associada - mesma trava
        // usada por notas/comentários/episódios, sem precisar reescrever aqui.
        MidiaLista item = midiaService.buscarComPermissao(midiaId, usuarioAtual);
        if (item.getStatus() != StatusMidia.ASSISTIDO) {
            throw new RegraDeNegocioException("Só é possível favoritar um título já assistido.");
        }
        if (favoritoRepository.existsByMidiaIdAndUsuarioId(midiaId, usuarioAtual.getId())) {
            throw new RegraDeNegocioException("Este título já está nos seus favoritos.");
        }

        try {
            return favoritoRepository.save(Favorito.builder().midia(item.getMidia()).usuario(usuarioAtual).build());
        } catch (DataIntegrityViolationException ex) {
            // Mesma corrida já tratada em ListaService.entrarNaLista: a checagem
            // acima não protege contra dois toques concorrentes no mesmo "+" -
            // UNIQUE(id_midia, id_usuario) é quem garante de verdade.
            throw new RegraDeNegocioException("Este título já está nos seus favoritos.");
        }
    }

    @Transactional
    public void remover(Long favoritoId, Usuario usuarioAtual) {
        Favorito favorito = favoritoRepository.findById(favoritoId)
                .orElseThrow(() -> new RecursoNaoEncontradoException("Favorito não encontrado."));

        if (!favorito.getUsuario().getId().equals(usuarioAtual.getId())) {
            throw new AccessDeniedException("Você só pode remover seus próprios favoritos.");
        }

        favoritoRepository.delete(favorito);
    }
}

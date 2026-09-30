package com.nossa_lista.service;

import com.nossa_lista.domain.Midia;
import com.nossa_lista.domain.MidiaLista;
import com.nossa_lista.domain.Nota;
import com.nossa_lista.domain.Usuario;
import com.nossa_lista.repository.NotaRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class NotaService {

    private final NotaRepository notaRepository;
    private final MidiaService midiaService;
    private final ListaEventBroker listaEventBroker;

    @Transactional
    public Nota avaliar(Long midiaId, int valor, Usuario usuarioAtual) {
        MidiaLista item = midiaService.buscarComPermissao(midiaId, usuarioAtual);
        Midia midia = item.getMidia();

        Nota nota = notaRepository.findByMidiaIdAndUsuarioId(midiaId, usuarioAtual.getId())
                .orElseGet(() -> Nota.builder().midia(midia).usuario(usuarioAtual).build());

        nota.setNota(valor);
        nota = notaRepository.save(nota);
        listaEventBroker.midiaAtualizada(item.getLista().getId());
        return nota;
    }
}

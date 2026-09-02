package com.nossa_lista.service;

import com.nossa_lista.domain.Midia;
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

    @Transactional
    public Nota avaliar(Long midiaId, int valor, Usuario usuarioAtual) {
        Midia midia = midiaService.buscarComPermissao(midiaId, usuarioAtual);

        Nota nota = notaRepository.findByMidiaIdAndUsuarioId(midiaId, usuarioAtual.getId())
                .orElseGet(() -> Nota.builder().midia(midia).usuario(usuarioAtual).build());

        nota.setNota(valor);
        return notaRepository.save(nota);
    }
}

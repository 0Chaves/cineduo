package com.nossa_lista.service;

import com.nossa_lista.domain.Lista;
import com.nossa_lista.domain.MembroLista;
import com.nossa_lista.domain.Usuario;
import com.nossa_lista.exception.RecursoNaoEncontradoException;
import com.nossa_lista.exception.RegraDeNegocioException;
import com.nossa_lista.repository.ListaRepository;
import com.nossa_lista.repository.MembroListaRepository;
import com.nossa_lista.repository.UsuarioRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.security.SecureRandom;
import java.util.List;

@Service
@RequiredArgsConstructor
public class ListaService {

    private static final String ALFABETO_CODIGO = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"; // sem 0/O/1/I/L, evita ambiguidade
    private static final int TAMANHO_CODIGO = 8;
    private static final int MAX_MEMBROS = 2;

    private final ListaRepository listaRepository;
    private final MembroListaRepository membroListaRepository;
    private final UsuarioRepository usuarioRepository;
    private final SecureRandom secureRandom = new SecureRandom();

    @Transactional
    public Lista criarLista(String nome, Usuario criador) {
        if (membroListaRepository.existsByUsuarioId(criador.getId())) {
            throw new RegraDeNegocioException("Você já participa de uma lista.");
        }

        Lista lista = Lista.builder()
                .nome(nome)
                .codigoConvite(gerarCodigoConvite())
                .criadoPor(criador)
                .build();
        lista = listaRepository.save(lista);

        membroListaRepository.save(MembroLista.builder()
                .lista(lista)
                .usuario(criador)
                .vaga(1)
                .build());

        marcarComoNaoPrimeiroLogin(criador);

        return lista;
    }

    @Transactional
    public Lista entrarNaLista(String codigoConvite, Usuario usuario) {
        if (membroListaRepository.existsByUsuarioId(usuario.getId())) {
            throw new RegraDeNegocioException("Você já participa de uma lista.");
        }

        Lista lista = listaRepository.findByCodigoConviteComCriadoPor(codigoConvite)
                .orElseThrow(() -> new RecursoNaoEncontradoException("Código de convite inválido."));

        if (membroListaRepository.countByListaId(lista.getId()) >= MAX_MEMBROS) {
            throw new RegraDeNegocioException("Esta lista já tem o número máximo de membros.");
        }

        try {
            membroListaRepository.save(MembroLista.builder()
                    .lista(lista)
                    .usuario(usuario)
                    .vaga(2)
                    .build());
        } catch (DataIntegrityViolationException ex) {
            // A checagem de contagem acima não protege contra duas entradas
            // concorrentes (ambas podem contar 1 membro antes de qualquer uma
            // salvar a sua) - UNIQUE(lista_id, vaga) é quem garante de verdade
            // que só uma das duas vence a vaga 2.
            throw new RegraDeNegocioException("Esta lista já tem o número máximo de membros.");
        }

        marcarComoNaoPrimeiroLogin(usuario);

        return lista;
    }

    @Transactional(readOnly = true)
    public Lista buscarMinhaLista(Usuario usuario) {
        MembroLista membro = membroListaRepository.findByUsuarioIdComLista(usuario.getId())
                .orElseThrow(() -> new RecursoNaoEncontradoException("Você ainda não participa de nenhuma lista."));
        return membro.getLista();
    }

    @Transactional(readOnly = true)
    public List<Usuario> listarMembros(Long listaId) {
        return membroListaRepository.findByListaIdComUsuario(listaId).stream()
                .map(MembroLista::getUsuario)
                .toList();
    }

    /**
     * Lança AccessDeniedException (403, via GlobalExceptionHandler) se o usuário
     * não for membro da lista informada. Reaproveitado por MidiaService/NotaService/
     * ComentarioService para restringir o acesso à dupla dona da lista.
     */
    @Transactional(readOnly = true)
    public void verificarMembro(Long listaId, Long usuarioId) {
        if (!membroListaRepository.existsByListaIdAndUsuarioId(listaId, usuarioId)) {
            throw new AccessDeniedException("Você não é membro desta lista.");
        }
    }

    /**
     * O usuarioAtual injetado via @AuthenticationPrincipal vem de uma consulta
     * feita pelo JwtAuthenticationFilter, fora da transação deste método - não
     * dá pra confiar em dirty-checking automático pra persistir essa mudança,
     * por isso o save explícito.
     */
    private void marcarComoNaoPrimeiroLogin(Usuario usuario) {
        usuario.setPrimeiroLogin(false);
        usuarioRepository.save(usuario);
    }

    private String gerarCodigoConvite() {
        String codigo;
        do {
            StringBuilder sb = new StringBuilder(TAMANHO_CODIGO);
            for (int i = 0; i < TAMANHO_CODIGO; i++) {
                sb.append(ALFABETO_CODIGO.charAt(secureRandom.nextInt(ALFABETO_CODIGO.length())));
            }
            codigo = sb.toString();
        } while (listaRepository.existsByCodigoConvite(codigo));
        return codigo;
    }
}

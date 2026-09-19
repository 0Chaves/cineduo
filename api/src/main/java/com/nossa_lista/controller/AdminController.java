package com.nossa_lista.controller;

import com.nossa_lista.domain.Usuario;
import com.nossa_lista.dto.BackfillDuracaoResponseDTO;
import com.nossa_lista.dto.BackfillEpisodiosResponseDTO;
import com.nossa_lista.enums.UserRole;
import com.nossa_lista.service.EpisodioService;
import com.nossa_lista.service.MidiaService;
import lombok.RequiredArgsConstructor;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * Operações administrativas de manutenção, sem relação com a lista de nenhum
 * usuário específico - por isso fica fora de ListaController/MidiaController,
 * que sempre operam sobre "a minha lista" de quem chama.
 */
@RestController
@RequestMapping("/admin")
@RequiredArgsConstructor
public class AdminController {

    private final MidiaService midiaService;
    private final EpisodioService episodioService;

    @PostMapping("/midias/backfill-duracao")
    public BackfillDuracaoResponseDTO backfillDuracao(@AuthenticationPrincipal Usuario usuarioAtual) {
        exigirAdmin(usuarioAtual);
        return midiaService.backfillDuracao();
    }

    @PostMapping("/midias/backfill-episodios")
    public BackfillEpisodiosResponseDTO backfillEpisodios(@AuthenticationPrincipal Usuario usuarioAtual) {
        exigirAdmin(usuarioAtual);
        return episodioService.backfillEpisodios();
    }

    private void exigirAdmin(Usuario usuarioAtual) {
        if (usuarioAtual.getRole() != UserRole.ADMIN) {
            throw new AccessDeniedException("Apenas administradores podem executar esta operação.");
        }
    }
}

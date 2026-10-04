package com.nossa_lista.controller;

import com.nossa_lista.domain.Usuario;
import com.nossa_lista.dto.AtualizacaoConteudoResponseDTO;
import com.nossa_lista.dto.BackfillAssociacoesResponseDTO;
import com.nossa_lista.dto.BackfillAtividadeMidiaIdResponseDTO;
import com.nossa_lista.dto.BackfillDuracaoResponseDTO;
import com.nossa_lista.dto.BackfillEpisodiosAssistidosResponseDTO;
import com.nossa_lista.dto.BackfillEpisodiosResponseDTO;
import com.nossa_lista.dto.BackfillGenerosResponseDTO;
import com.nossa_lista.dto.BackfillOrigemPerdidaResponseDTO;
import com.nossa_lista.dto.BackfillTipoAnimeResponseDTO;
import com.nossa_lista.dto.MigracaoCatalogoResponseDTO;
import com.nossa_lista.enums.UserRole;
import com.nossa_lista.service.AtividadeService;
import com.nossa_lista.service.EpisodioService;
import com.nossa_lista.service.MidiaAtualizacaoService;
import com.nossa_lista.service.MidiaMigracaoService;
import com.nossa_lista.service.MidiaService;
import lombok.RequiredArgsConstructor;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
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
    private final MidiaMigracaoService midiaMigracaoService;
    private final MidiaAtualizacaoService midiaAtualizacaoService;
    private final AtividadeService atividadeService;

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

    /**
     * Etapa 1 da restruturação de mídia compartilhada (ver migration V12):
     * cria MidiaLista pra cada Midia hoje existente, sem deduplicar ainda.
     * Idempotente - seguro rodar mais de uma vez.
     */
    @PostMapping("/midias/backfill-associacoes")
    public BackfillAssociacoesResponseDTO backfillAssociacoes(@AuthenticationPrincipal Usuario usuarioAtual) {
        exigirAdmin(usuarioAtual);
        return midiaMigracaoService.backfillAssociacoes();
    }

    /**
     * Etapa 2 (rodar só depois de confirmar que backfill-associacoes já
     * rodou e a API está servindo normalmente): deduplica mídias com o mesmo
     * (origem, idExterno, tipo). `?simulacao=true` roda tudo de verdade mas
     * desfaz no final (dry-run) - use antes de rodar pra valer.
     */
    @PostMapping("/midias/mesclar-duplicatas")
    public MigracaoCatalogoResponseDTO mesclarDuplicatas(@RequestParam(defaultValue = "false") boolean simulacao,
                                                          @AuthenticationPrincipal Usuario usuarioAtual) {
        exigirAdmin(usuarioAtual);
        return midiaMigracaoService.mesclarDuplicatas(simulacao);
    }

    /**
     * Rechama o provedor de origem de toda mídia importada e atualiza o que
     * mudou (conteúdo e/ou episódios novos), avisando as listas afetadas via
     * SSE. Pensado pra virar uma tarefa agendada no futuro.
     */
    @PostMapping("/midias/atualizar-conteudo")
    public AtualizacaoConteudoResponseDTO atualizarConteudo(@AuthenticationPrincipal Usuario usuarioAtual) {
        exigirAdmin(usuarioAtual);
        return midiaAtualizacaoService.atualizarConteudo();
    }

    /**
     * Reclassifica SERIE -> ANIME nas mídias do TMDB que já existiam antes da
     * detecção de anime existir (ver TmdbProvedorCatalogo.inferirTipo e
     * MidiaService.backfillTipoAnime). Idempotente - seguro rodar mais de uma vez.
     */
    @PostMapping("/midias/backfill-tipo-anime")
    public BackfillTipoAnimeResponseDTO backfillTipoAnime(@AuthenticationPrincipal Usuario usuarioAtual) {
        exigirAdmin(usuarioAtual);
        return midiaService.backfillTipoAnime();
    }

    /**
     * Recupera midiaId em atividades criadas antes dessa coluna existir (ver
     * migration V15 e AtividadeService.backfillMidiaId) - sem isso, notificações
     * antigas na aba Atividades ficam sem link pra página da mídia. Idempotente.
     */
    @PostMapping("/atividades/backfill-midia-id")
    public BackfillAtividadeMidiaIdResponseDTO backfillAtividadeMidiaId(@AuthenticationPrincipal Usuario usuarioAtual) {
        exigirAdmin(usuarioAtual);
        return atividadeService.backfillMidiaId();
    }

    /**
     * Rebusca no TMDB (por título) as mídias que perderam o idExterno na
     * migration V16 (origem OMDB/ANILIST, provedores removidos) e repovoa
     * conteúdo (ver MidiaService.backfillOrigemPerdida). Rodar antes de
     * backfill-episodios-assistidos - sem idExterno não há como sincronizar
     * episódio nenhum. Idempotente.
     */
    @PostMapping("/midias/backfill-origem-perdida")
    public BackfillOrigemPerdidaResponseDTO backfillOrigemPerdida(@AuthenticationPrincipal Usuario usuarioAtual) {
        exigirAdmin(usuarioAtual);
        return midiaService.backfillOrigemPerdida();
    }

    /**
     * Pra listas com status Assistido numa série/anime mas sem os episódios
     * regulares de fato marcados (ver EpisodioService.backfillEpisodiosAssistidos)
     * - sem isso, o tempo assistido do perfil não refletia o que já foi
     * assistido de verdade. Idempotente.
     */
    @PostMapping("/midias/backfill-episodios-assistidos")
    public BackfillEpisodiosAssistidosResponseDTO backfillEpisodiosAssistidos(@AuthenticationPrincipal Usuario usuarioAtual) {
        exigirAdmin(usuarioAtual);
        return episodioService.backfillEpisodiosAssistidos();
    }

    /**
     * Mídias importadas sem gênero associado - rebusca o detalhe no provedor
     * e resolve pro vocabulário fechado (ver MidiaService.backfillGeneros).
     * Rodar depois de backfill-origem-perdida, se aplicável. Idempotente.
     */
    @PostMapping("/midias/backfill-generos")
    public BackfillGenerosResponseDTO backfillGeneros(@AuthenticationPrincipal Usuario usuarioAtual) {
        exigirAdmin(usuarioAtual);
        return midiaService.backfillGeneros();
    }

    private void exigirAdmin(Usuario usuarioAtual) {
        if (usuarioAtual.getRole() != UserRole.ADMIN) {
            throw new AccessDeniedException("Apenas administradores podem executar esta operação.");
        }
    }
}

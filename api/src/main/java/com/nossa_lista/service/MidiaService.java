package com.nossa_lista.service;

import com.nossa_lista.domain.Genero;
import com.nossa_lista.domain.Lista;
import com.nossa_lista.domain.Midia;
import com.nossa_lista.domain.MidiaLista;
import com.nossa_lista.domain.Nota;
import com.nossa_lista.domain.Usuario;
import com.nossa_lista.dto.BackfillDuracaoItemDTO;
import com.nossa_lista.dto.BackfillDuracaoResponseDTO;
import com.nossa_lista.dto.BackfillGenerosResponseDTO;
import com.nossa_lista.dto.BackfillOrigemPerdidaResponseDTO;
import com.nossa_lista.dto.BackfillTipoAnimeResponseDTO;
import com.nossa_lista.dto.MidiaEscolhaRequestDTO;
import com.nossa_lista.dto.ResultadoBuscaCatalogoDTO;
import com.nossa_lista.enums.OrigemMidia;
import com.nossa_lista.enums.StatusMidia;
import com.nossa_lista.enums.TipoMidia;
import com.nossa_lista.exception.RecursoNaoEncontradoException;
import com.nossa_lista.exception.RegraDeNegocioException;
import com.nossa_lista.provider.TmdbProvedorCatalogo;
import com.nossa_lista.repository.EpisodioAssistidoRepository;
import com.nossa_lista.repository.MidiaListaRepository;
import com.nossa_lista.repository.MidiaRepository;
import com.nossa_lista.repository.NotaRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.Set;

@Service
@RequiredArgsConstructor
public class MidiaService {

    private final MidiaRepository midiaRepository;
    private final MidiaListaRepository midiaListaRepository;
    private final NotaRepository notaRepository;
    private final EpisodioAssistidoRepository episodioAssistidoRepository;
    private final ListaService listaService;
    private final CatalogoService catalogoService;
    private final TmdbProvedorCatalogo tmdbProvedorCatalogo;
    private final GeneroService generoService;
    private final ListaEventBroker listaEventBroker;
    private final AtividadeService atividadeService;

    @Transactional(readOnly = true)
    public List<MidiaLista> listarDaMinhaLista(StatusMidia filtro, Usuario usuarioAtual) {
        Lista lista = listaService.buscarMinhaLista(usuarioAtual);
        return filtro != null
                ? midiaListaRepository.findByListaIdAndStatusComMidiaEAdicionadoPorOrderByCriadoEmDesc(lista.getId(), filtro)
                : midiaListaRepository.findByListaIdComMidiaEAdicionadoPorOrderByCriadoEmDesc(lista.getId());
    }

    @Transactional(readOnly = true)
    public List<Nota> listarNotas(Long midiaId, Long listaId) {
        return notaRepository.findByMidiaIdAndListaId(midiaId, listaId);
    }

    /**
     * Ponto de entrada compartilhado por MidiaService/NotaService/ComentarioService/
     * EpisodioService/FavoritoService: garante que a mídia existe (404) e que a
     * lista de quem chamou tem essa mídia associada (403). Devolve MidiaLista, não
     * Midia - é ali que mora o status/dataAssistido/adicionadoPor específicos da
     * lista; quem quiser só o conteúdo faz `.getMidia()`.
     */
    @Transactional(readOnly = true)
    public MidiaLista buscarComPermissao(Long midiaId, Usuario usuarioAtual) {
        if (!midiaRepository.existsById(midiaId)) {
            throw new RecursoNaoEncontradoException("Mídia não encontrada.");
        }
        Lista lista = listaService.buscarMinhaLista(usuarioAtual);
        return midiaListaRepository.findByMidiaIdAndListaId(midiaId, lista.getId())
                .orElseThrow(() -> new AccessDeniedException("Esta mídia não está na sua lista."));
    }

    @Transactional
    public MidiaLista adicionarExterno(MidiaEscolhaRequestDTO dto, Usuario usuarioAtual) {
        Lista lista = listaService.buscarMinhaLista(usuarioAtual);

        // Chave (origem, idExterno, tipo): origem+idExterno sozinhos não bastam
        // porque o TMDB usa espaços de id numéricos independentes pra filme e
        // série, que podem colidir em valor.
        Midia midia = midiaRepository.findByOrigemAndIdExternoAndTipo(dto.origem(), dto.idExterno(), dto.tipo()).orElse(null);

        if (midia != null) {
            // Mídia já existe no catálogo compartilhado (outra lista já adicionou
            // este mesmo título) - só falta associar, sem chamar o provedor de novo.
            if (midiaListaRepository.existsByMidiaIdAndListaId(midia.getId(), lista.getId())) {
                throw new RegraDeNegocioException("Este título já foi adicionado à lista.");
            }
        } else {
            ResultadoBuscaCatalogoDTO resultado = catalogoService.buscarPorId(dto.origem(), dto.idExterno(), dto.tipo());
            midia = midiaRepository.save(Midia.builder()
                    .tipo(resultado.tipo())
                    .titulo(resultado.titulo())
                    .tituloOriginal(resultado.tituloOriginal())
                    .sinopse(resultado.sinopse())
                    .capaUrl(resultado.capaUrl())
                    .ano(resultado.ano())
                    .duracaoMinutos(resultado.duracaoMinutos())
                    .origem(resultado.origem())
                    .idExterno(resultado.idExterno())
                    .generos(generoService.resolverConhecidos(resultado.generos()))
                    .build());
        }

        MidiaLista item = midiaListaRepository.save(MidiaLista.builder()
                .lista(lista)
                .midia(midia)
                .adicionadoPor(usuarioAtual)
                .build());

        listaEventBroker.midiaAtualizada(lista.getId());
        atividadeService.midiaAdicionada(lista, midia, usuarioAtual);
        return item;
    }

    @Transactional
    public MidiaLista atualizarStatus(Long midiaId, StatusMidia novoStatus, LocalDateTime dataAssistidoInformada, Usuario usuarioAtual) {
        if (dataAssistidoInformada != null && dataAssistidoInformada.isAfter(LocalDateTime.now())) {
            throw new RegraDeNegocioException("A data assistida não pode ser no futuro.");
        }

        Lista lista = listaService.buscarMinhaLista(usuarioAtual);
        // Trava a linha antes de ler o status: sem isso, PATCHs sobrepostos
        // (toque repetido no mesmo botão) leem todos o status antigo e cada um
        // registra a mesma mudança de novo no feed de atividades.
        midiaListaRepository.findByMidiaIdAndListaIdParaAtualizacao(midiaId, lista.getId())
                .orElseThrow(() -> new RecursoNaoEncontradoException("Mídia não encontrada."));

        MidiaLista item = buscarComPermissao(midiaId, usuarioAtual);
        Midia midia = item.getMidia();

        // Mídia com tracking de episódio não pode pular direto pra ASSISTIDO
        // por aqui - os episódios são a fonte de verdade desse status (ver
        // EpisodioService.marcarTodos). O app nunca deveria de fato disparar
        // isso (intercepta o clique em "Assistido" antes), mas protege a API
        // contra um cliente que pule essa etapa.
        if (novoStatus == StatusMidia.ASSISTIDO && midia.suportaEpisodios() && item.getStatus() != StatusMidia.ASSISTIDO) {
            throw new RegraDeNegocioException("Esta mídia tem episódios: marque-os como assistidos para concluir.");
        }

        boolean statusMudou = item.getStatus() != novoStatus;
        // Voltar pra Fila é "começar do zero": limpa o progresso de episódio
        // pra não ficar incoerente com o status - sem isso, tocar em
        // qualquer episódio depois ressuscitava o Assistido sozinho
        // (EpisodioService.aplicarStatusDerivado só olha pra
        // EpisodioAssistido, que continuaria cheio). O app já confirma com o
        // usuário antes de chamar isto (ver MidiaDetailScreen); esta é a
        // garantia do lado do servidor, que vale independente do cliente.
        if (novoStatus == StatusMidia.FILA && midia.suportaEpisodios()) {
            episodioAssistidoRepository.deleteAll(episodioAssistidoRepository.findByListaIdAndMidiaId(lista.getId(), midiaId));
        }
        item.setStatus(novoStatus);
        if (novoStatus == StatusMidia.ASSISTIDO) {
            item.setDataAssistido(dataAssistidoInformada != null ? dataAssistidoInformada : LocalDateTime.now());
        } else {
            item.setDataAssistido(null);
        }
        item = midiaListaRepository.save(item);
        listaEventBroker.midiaAtualizada(lista.getId());
        if (statusMudou) {
            atividadeService.statusAlterado(lista, midia, novoStatus, usuarioAtual);
        }
        return item;
    }

    /**
     * "Remover" agora é sair da lista, não apagar o título do mundo - só
     * deleta a associação de quem chamou. Se, depois disso, nenhuma outra
     * lista mais tiver essa mídia, aí sim ela é apagada de verdade (cascata
     * limpa Temporada/Episodio/Nota/Comentario/Favorito remanescentes).
     */
    @Transactional
    public void remover(Long midiaId, Usuario usuarioAtual) {
        MidiaLista item = buscarComPermissao(midiaId, usuarioAtual);
        Midia midia = item.getMidia();
        Long listaId = item.getLista().getId();

        atividadeService.midiaRemovida(item.getLista(), midia, usuarioAtual);
        midiaListaRepository.delete(item);
        midiaListaRepository.flush(); // garante que o count abaixo já enxerga a remoção

        if (midiaListaRepository.countByMidiaId(midia.getId()) == 0) {
            midiaRepository.delete(midia);
        }

        listaEventBroker.midiaAtualizada(listaId);
    }

    /**
     * Preenche duracaoMinutos das mídias importadas (TMDB) que
     * ficaram sem esse dado por terem sido adicionadas antes do campo existir.
     * Uso único, disparado manualmente por um admin (ver AdminController) -
     * opera sobre o catálogo compartilhado inteiro, sem relação com nenhuma
     * lista específica (e, depois da deduplicação, roda sobre bem menos linhas
     * do que antes, já que não há mais duplicata por lista).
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
     * único campo e salva. O save() explícito é obrigatório aqui (não basta
     * contar com dirty checking): este método é chamado por backfillDuracao()
     * dentro da própria classe, e essa auto-invocação não passa pelo proxy do
     * Spring, então o @Transactional abaixo não entra em vigor - sem o
     * save(), findById() devolve a entidade já detached e a alteração nunca
     * chegaria a ser persistida.
     */
    @Transactional
    public void aplicarDuracaoBackfill(Long midiaId, int duracaoMinutos) {
        midiaRepository.findById(midiaId).ifPresent(midia -> {
            midia.setDuracaoMinutos(duracaoMinutos);
            midiaRepository.save(midia);
        });
    }

    /**
     * Reclassifica SERIE -> ANIME nas mídias do TMDB que já existiam antes de
     * TmdbProvedorCatalogo.inferirTipo detectar anime na busca - sem este
     * backfill ficariam SERIE pra sempre, já que a detecção só roda numa
     * busca nova, não no refresh regular (MidiaAtualizacaoService não compara
     * tipo). Só altera tipo; temporadas/episódios/EpisodioAssistido/notas/
     * comentários/favoritos já existentes são preservados - nenhum deles
     * depende de tipo além de Midia.suportaEpisodios(), que já trata SERIE e
     * ANIME da mesma forma.
     *
     * Uma colisão de UNIQUE(origem, idExterno, tipo) é teoricamente possível
     * (o mesmo título já cadastrado como SERIE, de antes desta detecção
     * existir, e como ANIME, criado por outra lista depois) - cai no catch
     * comum e aparece em comErro, sem derrubar o restante do lote.
     */
    public BackfillTipoAnimeResponseDTO backfillTipoAnime() {
        List<Midia> candidatas = midiaRepository.findByOrigemAndTipoAndIdExternoIsNotNull(OrigemMidia.TMDB, TipoMidia.SERIE);
        int reclassificadas = 0;
        List<BackfillDuracaoItemDTO> comErro = new ArrayList<>();

        for (Midia midia : candidatas) {
            try {
                if (tmdbProvedorCatalogo.isAnimeSerie(midia.getIdExterno())) {
                    aplicarReclassificacaoAnime(midia.getId());
                    reclassificadas++;
                }
            } catch (Exception e) {
                comErro.add(new BackfillDuracaoItemDTO(midia.getId(), midia.getTitulo(), e.getMessage()));
            }
        }
        return new BackfillTipoAnimeResponseDTO(candidatas.size(), reclassificadas, comErro);
    }

    /** Mesmo cuidado de aplicarDuracaoBackfill: save() explícito pelo mesmo motivo de self-invocation. */
    @Transactional
    public void aplicarReclassificacaoAnime(Long midiaId) {
        midiaRepository.findById(midiaId).ifPresent(midia -> {
            midia.setTipo(TipoMidia.ANIME);
            midiaRepository.save(midia);
        });
    }

    /**
     * Mídias que perderam o idExterno na migration V16 (origem OMDB/ANILIST
     * realocada pra TMDB sem id - ver motivação lá) ficam sem jeito de
     * sincronizar conteúdo/episódios até serem rebuscadas de verdade no TMDB.
     * Busca por título, exige o mesmo "formato" (filme bate só com filme;
     * série/anime bate com qualquer um dos dois, já que a classificação pode
     * mudar - ver TmdbProvedorCatalogo.inferirTipo) e o título idêntico
     * (ignorando caixa/espaços); mais de um resultado assim só é aceito se o
     * ano bater com o já salvo. Qualquer ambiguidade restante não arrisca
     * escolher errado - fica pra revisão manual.
     *
     * Repovoa tipo/título/sinopse/capa/ano/idExterno com o que o TMDB
     * devolveu; duracaoMinutos só é sobrescrito se o TMDB informou um valor
     * (senão mantém o que já existia). Uma colisão de UNIQUE(origem,
     * idExterno, tipo) é possível se esse mesmo título já foi readicionado do
     * zero por alguém depois da remoção da OMDb/AniList - nesse caso as duas
     * entradas precisam ser mescladas manualmente (ver
     * POST /admin/midias/mesclar-duplicatas), não algo pra decidir sozinho aqui.
     */
    public BackfillOrigemPerdidaResponseDTO backfillOrigemPerdida() {
        List<Midia> candidatas = midiaRepository.findByOrigemAndIdExternoIsNull(OrigemMidia.TMDB);
        int repovoadas = 0;
        List<BackfillDuracaoItemDTO> naoEncontradas = new ArrayList<>();
        List<BackfillDuracaoItemDTO> ambiguas = new ArrayList<>();
        List<BackfillDuracaoItemDTO> precisamMesclarManualmente = new ArrayList<>();
        List<BackfillDuracaoItemDTO> comErro = new ArrayList<>();

        for (Midia midia : candidatas) {
            try {
                List<ResultadoBuscaCatalogoDTO> resultados = tmdbProvedorCatalogo.buscar(midia.getTitulo());
                List<ResultadoBuscaCatalogoDTO> candidatosCorrespondentes = candidatosCorrespondentes(midia, resultados);
                if (candidatosCorrespondentes.isEmpty()) {
                    naoEncontradas.add(new BackfillDuracaoItemDTO(midia.getId(), midia.getTitulo(), "Nenhum resultado com o mesmo título e tipo no TMDB."));
                } else if (candidatosCorrespondentes.size() > 1) {
                    ambiguas.add(new BackfillDuracaoItemDTO(midia.getId(), midia.getTitulo(), "Mais de um resultado com o mesmo título no TMDB."));
                } else {
                    aplicarRepovoamento(midia.getId(), candidatosCorrespondentes.get(0));
                    repovoadas++;
                }
            } catch (DataIntegrityViolationException ex) {
                precisamMesclarManualmente.add(new BackfillDuracaoItemDTO(midia.getId(), midia.getTitulo(),
                        "Já existe mídia cadastrada com o mesmo título/tipo no TMDB - provável duplicata, resolva com POST /admin/midias/mesclar-duplicatas."));
            } catch (Exception e) {
                comErro.add(new BackfillDuracaoItemDTO(midia.getId(), midia.getTitulo(), e.getMessage()));
            }
        }
        return new BackfillOrigemPerdidaResponseDTO(candidatas.size(), repovoadas, naoEncontradas, ambiguas, precisamMesclarManualmente, comErro);
    }

    private List<ResultadoBuscaCatalogoDTO> candidatosCorrespondentes(Midia midia, List<ResultadoBuscaCatalogoDTO> resultados) {
        boolean eFilme = midia.getTipo() == TipoMidia.FILME;
        List<ResultadoBuscaCatalogoDTO> mesmoTituloEFormato = resultados.stream()
                .filter(r -> eFilme ? r.tipo() == TipoMidia.FILME : r.tipo() != TipoMidia.FILME)
                .filter(r -> r.titulo() != null && r.titulo().trim().equalsIgnoreCase(midia.getTitulo().trim()))
                .toList();
        if (mesmoTituloEFormato.size() <= 1 || midia.getAno() == null) {
            return mesmoTituloEFormato;
        }
        List<ResultadoBuscaCatalogoDTO> comMesmoAno = mesmoTituloEFormato.stream()
                .filter(r -> midia.getAno().equals(r.ano()))
                .toList();
        return comMesmoAno.size() == 1 ? comMesmoAno : mesmoTituloEFormato;
    }

    /** Mesmo cuidado de aplicarDuracaoBackfill: save() explícito pelo mesmo motivo de self-invocation. */
    @Transactional
    public void aplicarRepovoamento(Long midiaId, ResultadoBuscaCatalogoDTO dados) {
        midiaRepository.findById(midiaId).ifPresent(midia -> {
            midia.setTipo(dados.tipo());
            midia.setTitulo(dados.titulo());
            midia.setTituloOriginal(dados.tituloOriginal());
            midia.setSinopse(dados.sinopse());
            midia.setCapaUrl(dados.capaUrl());
            midia.setAno(dados.ano());
            if (dados.duracaoMinutos() != null) {
                midia.setDuracaoMinutos(dados.duracaoMinutos());
            }
            midia.setIdExterno(dados.idExterno());
            midiaRepository.save(midia);
        });
    }

    /**
     * Mídias importadas sem gênero associado - ou nunca tiveram (adicionadas
     * antes desta feature existir) ou ficaram sem jeito de resolver até
     * agora (ex: idExterno nulo até rodar backfillOrigemPerdida - rode esse
     * primeiro). Rebusca o detalhe (não a busca por título - só o detalhe
     * tem nome de gênero, ver TmdbProvedorCatalogo.generos) e resolve pro
     * vocabulário fechado via GeneroService.
     */
    public BackfillGenerosResponseDTO backfillGeneros() {
        List<Midia> candidatas = midiaRepository.findSemGenerosNaoManuaisComIdExterno(OrigemMidia.MANUAL);
        int atualizadas = 0;
        List<BackfillDuracaoItemDTO> semGenero = new ArrayList<>();
        List<BackfillDuracaoItemDTO> comErro = new ArrayList<>();

        for (Midia midia : candidatas) {
            try {
                ResultadoBuscaCatalogoDTO resultado = catalogoService.buscarPorId(midia.getOrigem(), midia.getIdExterno(), midia.getTipo());
                Set<Genero> generos = generoService.resolverConhecidos(resultado.generos());
                if (!generos.isEmpty()) {
                    aplicarGenerosBackfill(midia.getId(), generos);
                    atualizadas++;
                } else {
                    semGenero.add(new BackfillDuracaoItemDTO(midia.getId(), midia.getTitulo(),
                            "Provedor não informou gênero reconhecido para este título."));
                }
            } catch (Exception e) {
                comErro.add(new BackfillDuracaoItemDTO(midia.getId(), midia.getTitulo(), e.getMessage()));
            }
        }
        return new BackfillGenerosResponseDTO(candidatas.size(), atualizadas, semGenero, comErro);
    }

    /** Mesmo cuidado de aplicarDuracaoBackfill: save() explícito pelo mesmo motivo de self-invocation. */
    @Transactional
    public void aplicarGenerosBackfill(Long midiaId, Set<Genero> generos) {
        midiaRepository.findById(midiaId).ifPresent(midia -> {
            midia.setGeneros(generos);
            midiaRepository.save(midia);
        });
    }
}

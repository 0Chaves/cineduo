package com.nossa_lista.service;

import com.nossa_lista.domain.Episodio;
import com.nossa_lista.domain.Midia;
import com.nossa_lista.domain.Temporada;
import com.nossa_lista.dto.EpisodioExternoDTO;
import com.nossa_lista.dto.TemporadaExternaDTO;
import com.nossa_lista.exception.RecursoNaoEncontradoException;
import com.nossa_lista.repository.EpisodioRepository;
import com.nossa_lista.repository.MidiaRepository;
import com.nossa_lista.repository.TemporadaRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;

/**
 * Busca temporadas/episódios no provedor de origem de uma mídia e persiste.
 * Bean separado de EpisodioService de propósito: salvar() precisa do
 * @Transactional realmente em vigor, e chamá-lo a partir de um método não
 * transacional da MESMA classe (self-invocation) não passa pelo proxy do
 * Spring - mesmo cuidado já registrado em MidiaService.aplicarDuracaoBackfill.
 */
@Service
@RequiredArgsConstructor
public class TemporadaSincronizacaoService {

    private final MidiaRepository midiaRepository;
    private final TemporadaRepository temporadaRepository;
    private final EpisodioRepository episodioRepository;
    private final CatalogoService catalogoService;

    /**
     * Chamadas HTTP ao provedor acontecem aqui fora de qualquer transação -
     * evita prender uma conexão do pool do Hikari durante o tempo de rede.
     */
    public List<Temporada> buscarESincronizar(Midia midia) {
        List<TemporadaExternaDTO> externas = catalogoService.buscarTemporadas(midia.getOrigem(), midia.getIdExterno(), midia.getTipo());
        if (externas.isEmpty()) {
            return List.of();
        }
        try {
            salvar(midia.getId(), externas);
        } catch (DataIntegrityViolationException ex) {
            // Dois membros da lista abriram a mesma mídia nunca sincronizada ao
            // mesmo tempo - a UNIQUE(midia_id, numero) rejeitou o segundo INSERT.
            // Em vez de propagar esse 500 raro, lê o que o primeiro já gravou
            // (o retorno abaixo já cobre isso).
        }
        // Sempre relê pela query ordenada, em vez de devolver o que salvar()
        // acabou de gravar: aquilo sai na ordem do provedor (o TMDB manda
        // "Especiais", temporada 0, primeiro), e só a query põe Especiais por último.
        return temporadaRepository.findByMidiaIdComEpisodiosOrderByNumero(midia.getId());
    }

    @Transactional
    public List<Temporada> salvar(Long midiaId, List<TemporadaExternaDTO> externas) {
        Midia midia = midiaRepository.findById(midiaId)
                .orElseThrow(() -> new RecursoNaoEncontradoException("Mídia não encontrada."));

        List<Temporada> temporadas = new ArrayList<>();
        for (TemporadaExternaDTO t : externas) {
            Temporada temporada = temporadaRepository.save(
                    Temporada.builder().midia(midia).numero(t.numero()).nome(t.nome()).build());

            List<Episodio> episodios = t.episodios().stream()
                    .map(e -> paraEpisodio(temporada, e, midia))
                    .toList();
            temporada.setEpisodios(episodioRepository.saveAll(episodios));
            temporadas.add(temporada);
        }
        return temporadas;
    }

    /**
     * Usado pelo refresh administrativo (MidiaAtualizacaoService): busca a
     * lista fresca do provedor e insere só as combinações (temporada,episodio)
     * por número que ainda não existem - nunca edita ou remove o que já está
     * lá, pra não perder o progresso (EpisodioAssistido) de nenhuma lista.
     * Diferente de buscarESincronizar (primeira sincronização, do zero), aqui
     * a mídia já pode ter temporadas. Devolve se algo novo foi inserido.
     */
    @Transactional
    public boolean sincronizarNovosEpisodios(Midia midia) {
        List<TemporadaExternaDTO> externas = catalogoService.buscarTemporadas(midia.getOrigem(), midia.getIdExterno(), midia.getTipo());
        if (externas.isEmpty()) {
            return false;
        }
        List<Temporada> existentes = temporadaRepository.findByMidiaIdComEpisodiosOrderByNumero(midia.getId());
        Map<Integer, Temporada> temporadasPorNumero = existentes.stream()
                .collect(Collectors.toMap(Temporada::getNumero, t -> t));

        boolean mudou = false;
        for (TemporadaExternaDTO t : externas) {
            Temporada existente = temporadasPorNumero.get(t.numero());
            if (existente == null) {
                // Temporada inteira nova (ex: 2ª temporada anunciada) - cria do zero.
                Temporada nova = temporadaRepository.save(Temporada.builder().midia(midia).numero(t.numero()).nome(t.nome()).build());
                episodioRepository.saveAll(t.episodios().stream().map(e -> paraEpisodio(nova, e, midia)).toList());
                mudou = true;
                continue;
            }
            Set<Integer> episodiosExistentes = existente.getEpisodios().stream().map(Episodio::getNumero).collect(Collectors.toSet());
            List<Episodio> novos = t.episodios().stream()
                    .filter(e -> !episodiosExistentes.contains(e.numero()))
                    .map(e -> paraEpisodio(existente, e, midia))
                    .toList();
            if (!novos.isEmpty()) {
                episodioRepository.saveAll(novos);
                mudou = true;
            }
        }
        return mudou;
    }

    /** Fallback de duração: quando o provedor não manda (AniList/OMDb sempre, TMDB às vezes), usa a duração média já salva na mídia. */
    private Episodio paraEpisodio(Temporada temporada, EpisodioExternoDTO e, Midia midia) {
        return Episodio.builder()
                .temporada(temporada)
                .numero(e.numero())
                .titulo(e.titulo())
                .dataExibicao(e.dataExibicao())
                .duracaoMinutos(e.duracaoMinutos() != null ? e.duracaoMinutos() : midia.getDuracaoMinutos())
                .capaUrl(e.capaUrl())
                .build();
    }
}

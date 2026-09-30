package com.nossa_lista.provider;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import com.fasterxml.jackson.annotation.JsonProperty;
import com.nossa_lista.dto.EpisodioExternoDTO;
import com.nossa_lista.dto.ResultadoBuscaCatalogoDTO;
import com.nossa_lista.dto.TemporadaExternaDTO;
import com.nossa_lista.enums.OrigemMidia;
import com.nossa_lista.enums.TipoMidia;
import com.nossa_lista.exception.RecursoNaoEncontradoException;
import lombok.extern.slf4j.Slf4j;
import org.springframework.core.annotation.Order;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Component;
import org.springframework.web.client.HttpClientErrorException;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;

import java.util.List;
import java.util.Map;
import java.util.stream.IntStream;

/**
 * API GraphQL pública da AniList, usada especificamente para animes - nem TMDB
 * nem OMDb têm metadados de anime confiáveis. Assim como o antigo provedor
 * Jikan que substitui, nunca precisa de chave de API (limite de requisições
 * generoso o suficiente para o uso de uma dupla).
 */
@Slf4j
@Component
@Order(3)
public class AnilistProvedorCatalogo implements ProvedorCatalogo {

    private static final String BASE_URL = "https://graphql.anilist.co";

    private static final String QUERY_BUSCA = """
            query ($busca: String, $porPagina: Int) {
              Page(page: 1, perPage: $porPagina) {
                media(search: $busca, type: ANIME) {
                  id
                  title { romaji english }
                  description(asHtml: false)
                  coverImage { large }
                  startDate { year }
                  duration
                }
              }
            }
            """;

    private static final String QUERY_DETALHE = """
            query ($id: Int) {
              Media(id: $id, type: ANIME) {
                id
                title { romaji english }
                description(asHtml: false)
                coverImage { large }
                startDate { year }
                duration
                episodes
              }
            }
            """;

    private final RestClient restClient;

    public AnilistProvedorCatalogo(RestClient.Builder restClientBuilder) {
        this.restClient = restClientBuilder.baseUrl(BASE_URL).build();
    }

    @Override
    public OrigemMidia getOrigem() {
        return OrigemMidia.ANILIST;
    }

    @Override
    public boolean isDisponivel() {
        return true; // AniList não exige chave de API para consultas públicas
    }

    @Override
    public boolean suporta(TipoMidia tipo) {
        return tipo == TipoMidia.ANIME;
    }

    @Override
    public List<ResultadoBuscaCatalogoDTO> buscar(String titulo, TipoMidia tipo) {
        try {
            AnilistRequisicao requisicao = new AnilistRequisicao(QUERY_BUSCA, Map.of("busca", titulo, "porPagina", 10));
            AnilistBuscaResponse resposta = restClient.post()
                    .uri("")
                    .contentType(MediaType.APPLICATION_JSON)
                    .body(requisicao)
                    .retrieve()
                    .body(AnilistBuscaResponse.class);

            if (resposta == null || resposta.data() == null || resposta.data().page() == null
                    || resposta.data().page().media() == null) {
                return List.of();
            }

            return resposta.data().page().media().stream().map(this::mapear).toList();
        } catch (RestClientException ex) {
            log.warn("Falha ao buscar '{}' na AniList: {}", titulo, ex.getMessage());
            return List.of();
        }
    }

    @Override
    public ResultadoBuscaCatalogoDTO buscarPorId(String idExterno, TipoMidia tipo) {
        try {
            AnilistRequisicao requisicao = new AnilistRequisicao(QUERY_DETALHE, Map.of("id", Long.parseLong(idExterno)));
            AnilistDetalheResponse resposta = restClient.post()
                    .uri("")
                    .contentType(MediaType.APPLICATION_JSON)
                    .body(requisicao)
                    .retrieve()
                    .body(AnilistDetalheResponse.class);

            if (resposta == null || resposta.data() == null || resposta.data().media() == null) {
                throw new RecursoNaoEncontradoException("Título não encontrado na AniList: " + idExterno);
            }
            return mapear(resposta.data().media());
        } catch (HttpClientErrorException.NotFound ex) {
            throw new RecursoNaoEncontradoException("Título não encontrado na AniList: " + idExterno);
        }
    }

    private ResultadoBuscaCatalogoDTO mapear(AnilistMedia media) {
        AnilistTitle title = media.title();
        String titulo = title != null && title.english() != null ? title.english() : (title != null ? title.romaji() : null);
        String tituloOriginal = title != null ? title.romaji() : null;
        String capaUrl = media.coverImage() != null ? media.coverImage().large() : null;
        Integer ano = media.startDate() != null ? media.startDate().year() : null;

        return new ResultadoBuscaCatalogoDTO(
                OrigemMidia.ANILIST,
                String.valueOf(media.id()),
                TipoMidia.ANIME,
                titulo,
                tituloOriginal,
                limparDescricao(media.description()),
                capaUrl,
                ano,
                media.duration()
        );
    }

    /**
     * A AniList não modela temporadas dentro de uma entrada (cada
     * temporada/parte/sequência é um Media.id separado) e não tem
     * episódio-a-episódio confiável - só a contagem total. Gera episódios
     * genéricos numerados; duracaoMinutos fica null de propósito (o fallback
     * de TemporadaSincronizacaoService usa a duração média já salva na mídia,
     * evitando duas fontes de verdade pra duração).
     */
    @Override
    public List<TemporadaExternaDTO> buscarTemporadas(String idExterno, TipoMidia tipo) {
        try {
            AnilistRequisicao requisicao = new AnilistRequisicao(QUERY_DETALHE, Map.of("id", Long.parseLong(idExterno)));
            AnilistDetalheResponse resposta = restClient.post()
                    .uri("")
                    .contentType(MediaType.APPLICATION_JSON)
                    .body(requisicao)
                    .retrieve()
                    .body(AnilistDetalheResponse.class);

            if (resposta == null || resposta.data() == null || resposta.data().media() == null) {
                return List.of();
            }

            Integer episodios = resposta.data().media().episodes();
            if (episodios == null || episodios <= 0) {
                return List.of(); // ainda em exibição, ou a AniList não tem esse dado pra este título
            }

            List<EpisodioExternoDTO> episodiosGenericos = IntStream.rangeClosed(1, episodios)
                    .mapToObj(n -> new EpisodioExternoDTO(n, "Episódio " + n, null, null, null))
                    .toList();
            return List.of(new TemporadaExternaDTO(1, "Temporada 1", episodiosGenericos));
        } catch (RestClientException ex) {
            log.warn("Falha ao buscar episódios do anime AniList {}: {}", idExterno, ex.getMessage());
            return List.of();
        }
    }

    /** A descrição da AniList pode trazer tags HTML (ex: &lt;br&gt;) mesmo com asHtml: false. */
    private String limparDescricao(String descricao) {
        if (descricao == null) {
            return null;
        }
        return descricao.replaceAll("<[^>]+>", " ").replaceAll("\\s+", " ").strip();
    }

    private record AnilistRequisicao(String query, Map<String, Object> variables) {
    }

    @JsonIgnoreProperties(ignoreUnknown = true)
    private record AnilistBuscaResponse(@JsonProperty("data") AnilistBuscaData data) {
    }

    @JsonIgnoreProperties(ignoreUnknown = true)
    private record AnilistBuscaData(@JsonProperty("Page") AnilistPage page) {
    }

    @JsonIgnoreProperties(ignoreUnknown = true)
    private record AnilistPage(@JsonProperty("media") List<AnilistMedia> media) {
    }

    @JsonIgnoreProperties(ignoreUnknown = true)
    private record AnilistDetalheResponse(@JsonProperty("data") AnilistDetalheData data) {
    }

    @JsonIgnoreProperties(ignoreUnknown = true)
    private record AnilistDetalheData(@JsonProperty("Media") AnilistMedia media) {
    }

    @JsonIgnoreProperties(ignoreUnknown = true)
    private record AnilistMedia(
            @JsonProperty("id") Long id,
            @JsonProperty("title") AnilistTitle title,
            @JsonProperty("description") String description,
            @JsonProperty("coverImage") AnilistCoverImage coverImage,
            @JsonProperty("startDate") AnilistStartDate startDate,
            @JsonProperty("duration") Integer duration,
            @JsonProperty("episodes") Integer episodes
    ) {
    }

    @JsonIgnoreProperties(ignoreUnknown = true)
    private record AnilistTitle(@JsonProperty("romaji") String romaji, @JsonProperty("english") String english) {
    }

    @JsonIgnoreProperties(ignoreUnknown = true)
    private record AnilistCoverImage(@JsonProperty("large") String large) {
    }

    @JsonIgnoreProperties(ignoreUnknown = true)
    private record AnilistStartDate(@JsonProperty("year") Integer year) {
    }
}

package com.nossa_lista.provider;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import com.fasterxml.jackson.annotation.JsonProperty;
import com.nossa_lista.dto.ResultadoBuscaCatalogoDTO;
import com.nossa_lista.enums.OrigemMidia;
import com.nossa_lista.enums.TipoMidia;
import com.nossa_lista.exception.RecursoNaoEncontradoException;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.annotation.Order;
import org.springframework.stereotype.Component;
import org.springframework.util.StringUtils;
import org.springframework.web.client.HttpClientErrorException;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;

import java.util.List;

/**
 * Fonte primária de busca (filmes/séries). Cobre também animes "ocidentalizados"
 * que estejam catalogados como filme/série no TMDB, mas metadados específicos de
 * anime (estúdio, nº episódios) ficam a cargo do AnilistProvedorCatalogo.
 */
@Slf4j
@Component
@Order(1)
public class TmdbProvedorCatalogo implements ProvedorCatalogo {

    private static final String BASE_URL = "https://api.themoviedb.org/3";
    private static final String IMAGEM_BASE_URL = "https://image.tmdb.org/t/p/w500";

    private final RestClient restClient;
    private final String apiKey;

    public TmdbProvedorCatalogo(RestClient.Builder restClientBuilder, @Value("${tmdb.api-key:}") String apiKey) {
        this.restClient = restClientBuilder.baseUrl(BASE_URL).build();
        this.apiKey = apiKey;
    }

    @Override
    public OrigemMidia getOrigem() {
        return OrigemMidia.TMDB;
    }

    @Override
    public boolean isDisponivel() {
        return StringUtils.hasText(apiKey);
    }

    @Override
    public boolean suporta(TipoMidia tipo) {
        return tipo == TipoMidia.FILME || tipo == TipoMidia.SERIE;
    }

    @Override
    public List<ResultadoBuscaCatalogoDTO> buscar(String titulo, TipoMidia tipo) {
        try {
            TmdbBuscaResponse resposta = restClient.get()
                    .uri(uri -> uri.path("/search/multi")
                            .queryParam("api_key", apiKey)
                            .queryParam("query", titulo)
                            .queryParam("language", "pt-BR")
                            .build())
                    .retrieve()
                    .body(TmdbBuscaResponse.class);

            if (resposta == null || resposta.results() == null) {
                return List.of();
            }

            return resposta.results().stream()
                    .filter(item -> "movie".equals(item.mediaType()) || "tv".equals(item.mediaType()))
                    .map(item -> mapear(item, "movie".equals(item.mediaType()) ? TipoMidia.FILME : TipoMidia.SERIE))
                    .toList();
        } catch (RestClientException ex) {
            log.warn("Falha ao buscar '{}' no TMDB: {}", titulo, ex.getMessage());
            return List.of();
        }
    }

    @Override
    public ResultadoBuscaCatalogoDTO buscarPorId(String idExterno, TipoMidia tipo) {
        String caminho = tipo == TipoMidia.FILME ? "/movie/" : "/tv/";
        try {
            TmdbItem item = restClient.get()
                    .uri(uri -> uri.path(caminho + idExterno)
                            .queryParam("api_key", apiKey)
                            .queryParam("language", "pt-BR")
                            .build())
                    .retrieve()
                    .body(TmdbItem.class);

            if (item == null) {
                throw new RecursoNaoEncontradoException("Título não encontrado no TMDB: " + idExterno);
            }
            return mapear(item, tipo);
        } catch (HttpClientErrorException.NotFound ex) {
            throw new RecursoNaoEncontradoException("Título não encontrado no TMDB: " + idExterno);
        }
    }

    private ResultadoBuscaCatalogoDTO mapear(TmdbItem item, TipoMidia tipo) {
        String titulo = item.title() != null ? item.title() : item.name();
        String tituloOriginal = item.originalTitle() != null ? item.originalTitle() : item.originalName();
        String data = item.releaseDate() != null ? item.releaseDate() : item.firstAirDate();
        String capaUrl = item.posterPath() != null ? IMAGEM_BASE_URL + item.posterPath() : null;
        Integer duracaoMinutos = item.runtime() != null
                ? item.runtime()
                : (item.episodeRunTime() != null && !item.episodeRunTime().isEmpty() ? item.episodeRunTime().get(0) : null);

        return new ResultadoBuscaCatalogoDTO(
                OrigemMidia.TMDB,
                String.valueOf(item.id()),
                tipo,
                titulo,
                tituloOriginal,
                item.overview(),
                capaUrl,
                extrairAno(data),
                duracaoMinutos
        );
    }

    private Integer extrairAno(String data) {
        if (data == null || data.length() < 4) {
            return null;
        }
        try {
            return Integer.parseInt(data.substring(0, 4));
        } catch (NumberFormatException ex) {
            return null;
        }
    }

    @JsonIgnoreProperties(ignoreUnknown = true)
    private record TmdbBuscaResponse(@JsonProperty("results") List<TmdbItem> results) {
    }

    @JsonIgnoreProperties(ignoreUnknown = true)
    private record TmdbItem(
            @JsonProperty("id") Long id,
            @JsonProperty("media_type") String mediaType,
            @JsonProperty("title") String title,
            @JsonProperty("name") String name,
            @JsonProperty("original_title") String originalTitle,
            @JsonProperty("original_name") String originalName,
            @JsonProperty("overview") String overview,
            @JsonProperty("poster_path") String posterPath,
            @JsonProperty("release_date") String releaseDate,
            @JsonProperty("first_air_date") String firstAirDate,
            @JsonProperty("runtime") Integer runtime,
            @JsonProperty("episode_run_time") List<Integer> episodeRunTime
    ) {
    }
}

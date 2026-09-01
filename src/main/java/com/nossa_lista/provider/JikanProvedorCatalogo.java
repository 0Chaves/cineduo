package com.nossa_lista.provider;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import com.fasterxml.jackson.annotation.JsonProperty;
import com.nossa_lista.dto.ResultadoBuscaCatalogoDTO;
import com.nossa_lista.enums.OrigemMidia;
import com.nossa_lista.enums.TipoMidia;
import com.nossa_lista.exception.RecursoNaoEncontradoException;
import lombok.extern.slf4j.Slf4j;
import org.springframework.core.annotation.Order;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;

import java.util.List;

/**
 * Wrapper não-oficial (mas estável e amplamente usado) do MyAnimeList, usado
 * especificamente para animes - nem TMDB nem OMDb têm metadados de anime
 * confiáveis. Único provedor que nunca precisa de chave de API.
 */
@Slf4j
@Component
@Order(3)
public class JikanProvedorCatalogo implements ProvedorCatalogo {

    private static final String BASE_URL = "https://api.jikan.moe/v4";

    private final RestClient restClient;

    public JikanProvedorCatalogo(RestClient.Builder restClientBuilder) {
        this.restClient = restClientBuilder.baseUrl(BASE_URL).build();
    }

    @Override
    public OrigemMidia getOrigem() {
        return OrigemMidia.JIKAN;
    }

    @Override
    public boolean isDisponivel() {
        return true; // Jikan não exige chave de API
    }

    @Override
    public boolean suporta(TipoMidia tipo) {
        return tipo == TipoMidia.ANIME;
    }

    @Override
    public List<ResultadoBuscaCatalogoDTO> buscar(String titulo, TipoMidia tipo) {
        try {
            JikanBuscaResponse resposta = restClient.get()
                    .uri(uri -> uri.path("/anime")
                            .queryParam("q", titulo)
                            .queryParam("limit", 10)
                            .build())
                    .retrieve()
                    .body(JikanBuscaResponse.class);

            if (resposta == null || resposta.data() == null) {
                return List.of();
            }

            return resposta.data().stream().map(this::mapear).toList();
        } catch (RestClientException ex) {
            log.warn("Falha ao buscar '{}' no Jikan: {}", titulo, ex.getMessage());
            return List.of();
        }
    }

    @Override
    public ResultadoBuscaCatalogoDTO buscarPorId(String idExterno, TipoMidia tipo) {
        JikanDetalheResponse resposta = restClient.get()
                .uri("/anime/{id}", idExterno)
                .retrieve()
                .body(JikanDetalheResponse.class);

        if (resposta == null || resposta.data() == null) {
            throw new RecursoNaoEncontradoException("Título não encontrado no Jikan: " + idExterno);
        }
        return mapear(resposta.data());
    }

    private ResultadoBuscaCatalogoDTO mapear(JikanAnimeItem item) {
        String capaUrl = item.images() != null && item.images().jpg() != null
                ? item.images().jpg().largeImageUrl()
                : null;
        String titulo = item.titleEnglish() != null ? item.titleEnglish() : item.title();

        return new ResultadoBuscaCatalogoDTO(
                OrigemMidia.JIKAN,
                String.valueOf(item.malId()),
                TipoMidia.ANIME,
                titulo,
                item.title(),
                item.synopsis(),
                capaUrl,
                item.year()
        );
    }

    @JsonIgnoreProperties(ignoreUnknown = true)
    private record JikanBuscaResponse(@JsonProperty("data") List<JikanAnimeItem> data) {
    }

    @JsonIgnoreProperties(ignoreUnknown = true)
    private record JikanDetalheResponse(@JsonProperty("data") JikanAnimeItem data) {
    }

    @JsonIgnoreProperties(ignoreUnknown = true)
    private record JikanAnimeItem(
            @JsonProperty("mal_id") Long malId,
            @JsonProperty("title") String title,
            @JsonProperty("title_english") String titleEnglish,
            @JsonProperty("synopsis") String synopsis,
            @JsonProperty("year") Integer year,
            @JsonProperty("images") JikanImagens images
    ) {
    }

    @JsonIgnoreProperties(ignoreUnknown = true)
    private record JikanImagens(@JsonProperty("jpg") JikanImagensJpg jpg) {
    }

    @JsonIgnoreProperties(ignoreUnknown = true)
    private record JikanImagensJpg(@JsonProperty("large_image_url") String largeImageUrl) {
    }
}

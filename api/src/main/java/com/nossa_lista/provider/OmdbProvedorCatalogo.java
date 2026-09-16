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
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;

import java.util.List;

/**
 * Fonte secundária (fallback do TMDB), dados originados do IMDB. A busca (s=)
 * não traz sinopse - só o detalhe por imdbID (i=) traz o Plot completo, por
 * isso buscarPorId sempre refaz a chamada em vez de reaproveitar o resultado
 * da busca.
 */
@Slf4j
@Component
@Order(2)
public class OmdbProvedorCatalogo implements ProvedorCatalogo {

    private static final String BASE_URL = "https://www.omdbapi.com";

    private final RestClient restClient;
    private final String apiKey;

    public OmdbProvedorCatalogo(RestClient.Builder restClientBuilder, @Value("${omdb.api-key:}") String apiKey) {
        this.restClient = restClientBuilder.baseUrl(BASE_URL).build();
        this.apiKey = apiKey;
    }

    @Override
    public OrigemMidia getOrigem() {
        return OrigemMidia.OMDB;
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
            OmdbBuscaResponse resposta = restClient.get()
                    .uri(uri -> uri.path("/")
                            .queryParam("s", titulo)
                            .queryParam("type", tipo == TipoMidia.FILME ? "movie" : "series")
                            .queryParam("apikey", apiKey)
                            .build())
                    .retrieve()
                    .body(OmdbBuscaResponse.class);

            if (resposta == null || !"True".equalsIgnoreCase(resposta.response()) || resposta.search() == null) {
                return List.of();
            }

            return resposta.search().stream().map(this::mapear).toList();
        } catch (RestClientException ex) {
            log.warn("Falha ao buscar '{}' no OMDb: {}", titulo, ex.getMessage());
            return List.of();
        }
    }

    @Override
    public ResultadoBuscaCatalogoDTO buscarPorId(String idExterno, TipoMidia tipo) {
        OmdbItem item = restClient.get()
                .uri(uri -> uri.path("/")
                        .queryParam("i", idExterno)
                        .queryParam("plot", "full")
                        .queryParam("apikey", apiKey)
                        .build())
                .retrieve()
                .body(OmdbItem.class);

        if (item == null || !"True".equalsIgnoreCase(item.response())) {
            throw new RecursoNaoEncontradoException("Título não encontrado no OMDb: " + idExterno);
        }
        return mapear(item);
    }

    private ResultadoBuscaCatalogoDTO mapear(OmdbItem item) {
        TipoMidia tipo = "series".equalsIgnoreCase(item.type()) ? TipoMidia.SERIE : TipoMidia.FILME;
        String capaUrl = (item.poster() == null || "N/A".equals(item.poster())) ? null : item.poster();

        return new ResultadoBuscaCatalogoDTO(
                OrigemMidia.OMDB,
                item.imdbId(),
                tipo,
                item.title(),
                null,
                item.plot(),
                capaUrl,
                extrairAno(item.year()),
                extrairDuracao(item.runtime())
        );
    }

    private Integer extrairAno(String ano) {
        if (ano == null || ano.length() < 4) {
            return null;
        }
        try {
            return Integer.parseInt(ano.substring(0, 4));
        } catch (NumberFormatException ex) {
            return null;
        }
    }

    /** A OMDb devolve a duração como texto livre, ex: "142 min" (ou "N/A"). */
    private Integer extrairDuracao(String runtime) {
        if (runtime == null) {
            return null;
        }
        String digitos = runtime.replaceAll("[^0-9]", "");
        if (digitos.isEmpty()) {
            return null;
        }
        try {
            return Integer.parseInt(digitos);
        } catch (NumberFormatException ex) {
            return null;
        }
    }

    @JsonIgnoreProperties(ignoreUnknown = true)
    private record OmdbBuscaResponse(
            @JsonProperty("Search") List<OmdbItem> search,
            @JsonProperty("Response") String response
    ) {
    }

    @JsonIgnoreProperties(ignoreUnknown = true)
    private record OmdbItem(
            @JsonProperty("Title") String title,
            @JsonProperty("Year") String year,
            @JsonProperty("imdbID") String imdbId,
            @JsonProperty("Type") String type,
            @JsonProperty("Poster") String poster,
            @JsonProperty("Plot") String plot,
            @JsonProperty("Runtime") String runtime,
            @JsonProperty("Response") String response
    ) {
    }
}

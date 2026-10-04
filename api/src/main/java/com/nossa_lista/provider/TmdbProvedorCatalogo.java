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
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.annotation.Order;
import org.springframework.stereotype.Component;
import org.springframework.util.StringUtils;
import org.springframework.web.client.HttpClientErrorException;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;

import java.time.LocalDate;
import java.time.format.DateTimeParseException;
import java.util.List;
import java.util.Objects;

/**
 * Único provedor de catálogo ativo hoje (ver TvdbProvedorCatalogo para o
 * próximo a entrar). Cobre filme e série; para série, ainda infere se é
 * anime (ver inferirTipo) já que o TMDB não tem um tipo "anime" dedicado -
 * só metadados especializados de anime (estúdio, etc) ficam de fora.
 */
@Slf4j
@Component
@Order(1)
public class TmdbProvedorCatalogo implements ProvedorCatalogo {

    private static final String BASE_URL = "https://api.themoviedb.org/3";
    private static final String IMAGEM_BASE_URL = "https://image.tmdb.org/t/p/w500";

    /**
     * O TMDB não tem um campo "é anime" - a heurística usada (confirmada contra
     * a API real: Naruto bate, Rick and Morty - mesmo gênero, origem diferente -
     * é corretamente excluído) é gênero Animação + origem/idioma japonês.
     */
    private static final int GENERO_ANIMACAO = 16;
    private static final String IDIOMA_JAPONES = "ja";
    private static final String PAIS_JAPAO = "JP";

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
    public List<ResultadoBuscaCatalogoDTO> buscar(String titulo) {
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
                    .map(item -> mapear(item, inferirTipo(item)))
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

    /**
     * Exposto especificamente pro backfill de reclassificação (ver
     * MidiaService.backfillTipoAnime) - rebusca o detalhe da série e aplica
     * a mesma heurística de inferirTipo. Não reusa buscarPorId porque o DTO
     * genérico (ResultadoBuscaCatalogoDTO) não carrega gênero/origem - são
     * detalhes específicos do TMDB que não fazem sentido vazar pra outros
     * provedores (ver ProvedorCatalogo).
     */
    public boolean isAnimeSerie(String idExterno) {
        TmdbItem item = restClient.get()
                .uri(uri -> uri.path("/tv/" + idExterno)
                        .queryParam("api_key", apiKey)
                        .queryParam("language", "pt-BR")
                        .build())
                .retrieve()
                .body(TmdbItem.class);
        if (item == null) {
            throw new RecursoNaoEncontradoException("Título não encontrado no TMDB: " + idExterno);
        }
        return isAnime(item);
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
                duracaoMinutos,
                generos(item)
        );
    }

    /**
     * Só o detalhe (/tv/{id}, /movie/{id}) devolve `genres` com nome - a
     * busca (/search/multi) só tem `genre_ids` sem nome, então aqui sai
     * vazio nesse caso (sem problema: resolver gênero pra persistir só
     * acontece depois de buscarPorId, no momento de adicionar de fato).
     */
    private List<String> generos(TmdbItem item) {
        if (item.genres() == null) {
            return List.of();
        }
        return item.genres().stream()
                .map(TmdbGenero::name)
                .filter(Objects::nonNull)
                .toList();
    }

    /**
     * Anime só é inferido para séries (media_type "tv") - um filme de anime
     * (ex: Ghibli) continua FILME. Rotular filme de anime como ANIME exigiria
     * Midia.suportaEpisodios() parar de assumir "ANIME implica temporadas",
     * o que fica fora do escopo desta detecção.
     */
    private TipoMidia inferirTipo(TmdbItem item) {
        if ("movie".equals(item.mediaType())) {
            return TipoMidia.FILME;
        }
        return isAnime(item) ? TipoMidia.ANIME : TipoMidia.SERIE;
    }

    private boolean isAnime(TmdbItem item) {
        boolean japones = (item.originCountry() != null && item.originCountry().contains(PAIS_JAPAO))
                || IDIOMA_JAPONES.equals(item.originalLanguage());
        return temGeneroAnimacao(item) && japones;
    }

    /**
     * A busca (/search/multi) devolve genre_ids (ints crus); o detalhe
     * (/tv/{id}, usado por isAnimeSerie) devolve genres (objetos {id, name})
     * - os dois formatos reais da própria API, confirmados contra ela.
     */
    private boolean temGeneroAnimacao(TmdbItem item) {
        if (item.genreIds() != null) {
            return item.genreIds().contains(GENERO_ANIMACAO);
        }
        if (item.genres() != null) {
            return item.genres().stream().anyMatch(g -> g.id() != null && g.id() == GENERO_ANIMACAO);
        }
        return false;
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

    /**
     * Filmes não têm temporada. Para séries, usa o array `seasons` que a
     * própria chamada de detalhe já devolve (contagem/nome por temporada) para
     * descobrir quais temporadas existem, depois busca cada uma
     * individualmente (é onde vêm os episódios de fato). Uma temporada
     * falhando não derruba as outras.
     */
    @Override
    public List<TemporadaExternaDTO> buscarTemporadas(String idExterno, TipoMidia tipo) {
        // SERIE e ANIME usam o mesmo detalhe /tv/{id} com `seasons` - só FILME
        // (e um anime-filme, que fica tipado FILME - ver inferirTipo) não tem.
        if (tipo == TipoMidia.FILME) {
            return List.of();
        }
        try {
            TmdbItem serie = restClient.get()
                    .uri(uri -> uri.path("/tv/" + idExterno)
                            .queryParam("api_key", apiKey)
                            .queryParam("language", "pt-BR")
                            .build())
                    .retrieve()
                    .body(TmdbItem.class);

            if (serie == null || serie.seasons() == null) {
                return List.of();
            }

            return serie.seasons().stream()
                    .filter(s -> s.seasonNumber() != null && s.episodeCount() != null && s.episodeCount() > 0)
                    .map(s -> buscarTemporada(idExterno, s))
                    .filter(Objects::nonNull)
                    .toList();
        } catch (RestClientException ex) {
            log.warn("Falha ao buscar temporadas da série TMDB {}: {}", idExterno, ex.getMessage());
            return List.of();
        }
    }

    private TemporadaExternaDTO buscarTemporada(String idExterno, TmdbSeasonSummary resumo) {
        try {
            TmdbSeasonResponse temporada = restClient.get()
                    .uri(uri -> uri.path("/tv/" + idExterno + "/season/" + resumo.seasonNumber())
                            .queryParam("api_key", apiKey)
                            .queryParam("language", "pt-BR")
                            .build())
                    .retrieve()
                    .body(TmdbSeasonResponse.class);

            if (temporada == null || temporada.episodes() == null) {
                return null;
            }

            List<EpisodioExternoDTO> episodios = temporada.episodes().stream()
                    .map(e -> new EpisodioExternoDTO(
                            e.episodeNumber(),
                            e.name(),
                            extrairData(e.airDate()),
                            e.runtime(),
                            e.stillPath() != null ? IMAGEM_BASE_URL + e.stillPath() : null))
                    .toList();

            String nome = StringUtils.hasText(temporada.name()) ? temporada.name() : resumo.name();
            return new TemporadaExternaDTO(resumo.seasonNumber(), nome, episodios);
        } catch (RestClientException ex) {
            log.warn("Falha ao buscar temporada {} da série TMDB {}: {}", resumo.seasonNumber(), idExterno, ex.getMessage());
            return null; // filtrado depois via Objects::nonNull - uma temporada falhar não derruba as outras
        }
    }

    private LocalDate extrairData(String data) {
        try {
            return data != null ? LocalDate.parse(data) : null;
        } catch (DateTimeParseException ex) {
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
            @JsonProperty("episode_run_time") List<Integer> episodeRunTime,
            @JsonProperty("seasons") List<TmdbSeasonSummary> seasons,
            @JsonProperty("genre_ids") List<Integer> genreIds,
            @JsonProperty("genres") List<TmdbGenero> genres,
            @JsonProperty("origin_country") List<String> originCountry,
            @JsonProperty("original_language") String originalLanguage
    ) {
    }

    @JsonIgnoreProperties(ignoreUnknown = true)
    private record TmdbGenero(@JsonProperty("id") Integer id, @JsonProperty("name") String name) {
    }

    @JsonIgnoreProperties(ignoreUnknown = true)
    private record TmdbSeasonSummary(
            @JsonProperty("season_number") Integer seasonNumber,
            @JsonProperty("name") String name,
            @JsonProperty("episode_count") Integer episodeCount
    ) {
    }

    @JsonIgnoreProperties(ignoreUnknown = true)
    private record TmdbSeasonResponse(
            @JsonProperty("name") String name,
            @JsonProperty("episodes") List<TmdbEpisodeItem> episodes
    ) {
    }

    @JsonIgnoreProperties(ignoreUnknown = true)
    private record TmdbEpisodeItem(
            @JsonProperty("episode_number") Integer episodeNumber,
            @JsonProperty("name") String name,
            @JsonProperty("air_date") String airDate,
            @JsonProperty("runtime") Integer runtime,
            @JsonProperty("still_path") String stillPath
    ) {
    }
}

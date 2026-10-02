package com.nossa_lista.provider;

import com.nossa_lista.dto.ResultadoBuscaCatalogoDTO;
import com.nossa_lista.dto.TemporadaExternaDTO;
import com.nossa_lista.enums.OrigemMidia;
import com.nossa_lista.enums.TipoMidia;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.annotation.Order;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;

import java.util.List;

/**
 * Segunda opção de catálogo, em conjunto com o TMDB - ainda NÃO implementado
 * de propósito. Este arquivo é só o esqueleto já plugado na arquitetura
 * (@Component, injetado em CatalogoService junto dos outros ProvedorCatalogo)
 * pra quando formos de fato integrar a TVDB: isDisponivel() abaixo é fixo
 * `false`, então CatalogoService já pula este provedor hoje, mesmo que
 * alguém configure tvdb.api-key sem querer.
 *
 * Roteiro para implementar de verdade (conferir contra
 * https://thetvdb.github.io/v4-api/ antes de codar - os nomes de campo/rotas
 * abaixo são de memória, não foram testados contra uma resposta real):
 *
 * 1. Autenticação: diferente do TMDB (api_key direto na query), a TVDB v4
 *    exige troca prévia por token. POST /login com {"apikey": "...", "pin":
 *    "..."} (pin só é necessário pra chave de usuário "subscriber"; chave de
 *    projeto não precisa) devolve um JWT em data.token, usado depois como
 *    header "Authorization: Bearer {token}" em toda chamada. O token dura
 *    cerca de 1 mês - para o volume de uso deste app (uma dupla), dá pra
 *    autenticar uma vez no startup/primeira chamada e cachear em memória, com
 *    um retry-após-401 relogando, em vez de logar a cada requisição.
 * 2. Busca: GET /search?query={titulo}&type=series (ou "movie"). Devolve uma
 *    lista com (confirmar nomes exatos) tvdb_id, name, overview, image_url,
 *    year.
 * 3. Detalhe: GET /series/{id}/extended ou /movies/{id}/extended.
 * 4. Episódios (só série): GET /series/{id}/episodes/default - trazer
 *    runtime por episódio é o ponto principal de valor da TVDB aqui (é
 *    exatamente a falta de duração real por episódio na OMDb/AniList que
 *    motivou a remoção delas - ver histórico do CatalogoService).
 *
 * Quando isto for implementado: trocar isDisponivel() para checar a chave
 * configurada (mesmo padrão do TmdbProvedorCatalogo) e adicionar
 * 'TVDB' já está liberado em OrigemMidia e na constraint chk_midias_origem
 * (ver migration V16) - nenhuma mudança de schema deve ser necessária.
 */
@Component
@Order(2)
public class TvdbProvedorCatalogo implements ProvedorCatalogo {

    private static final String BASE_URL = "https://api4.thetvdb.com/v4";

    private final RestClient restClient;
    private final String apiKey;

    public TvdbProvedorCatalogo(RestClient.Builder restClientBuilder, @Value("${tvdb.api-key:}") String apiKey) {
        this.restClient = restClientBuilder.baseUrl(BASE_URL).build();
        this.apiKey = apiKey;
    }

    @Override
    public OrigemMidia getOrigem() {
        return OrigemMidia.TVDB;
    }

    @Override
    public boolean isDisponivel() {
        // Fixo false até a implementação real existir (ver javadoc da classe) -
        // de propósito NÃO olha pra apiKey, pra nunca cair nos métodos abaixo
        // só porque alguém configurou a chave sem terminar a implementação.
        return false;
    }

    @Override
    public List<ResultadoBuscaCatalogoDTO> buscar(String titulo) {
        throw naoImplementado();
    }

    @Override
    public ResultadoBuscaCatalogoDTO buscarPorId(String idExterno, TipoMidia tipo) {
        throw naoImplementado();
    }

    @Override
    public List<TemporadaExternaDTO> buscarTemporadas(String idExterno, TipoMidia tipo) {
        throw naoImplementado();
    }

    private UnsupportedOperationException naoImplementado() {
        return new UnsupportedOperationException(
                "TvdbProvedorCatalogo ainda não implementado - ver javadoc da classe. " +
                        "Não deveria ser chamado: isDisponivel() devolve false.");
    }
}

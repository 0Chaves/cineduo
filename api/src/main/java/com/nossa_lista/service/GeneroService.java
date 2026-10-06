package com.nossa_lista.service;

import com.nossa_lista.domain.Genero;
import com.nossa_lista.repository.GeneroRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * Resolve nomes de gênero vindos do provedor (TMDB) para o vocabulário
 * fechado desta aplicação (ver migration V17) - nunca cria gênero novo em
 * runtime, só os 17 da seed existem. Nome fora da seed é silenciosamente
 * ignorado, não é erro.
 */
@Service
@RequiredArgsConstructor
public class GeneroService {

    /**
     * O TMDB devolve "Action & Adventure" como gênero combinado de série (não
     * existe pra filme) - em vez de uma 18ª linha pra isso, tratamos como
     * atalho pros dois gêneros que já existem na seed.
     */
    private static final Map<String, List<String>> MAPEAMENTOS_ESPECIAIS = Map.of(
            "Action & Adventure", List.of("Ação", "Aventura")
    );

    private final GeneroRepository generoRepository;

    public Set<Genero> resolverConhecidos(List<String> nomesTmdb) {
        Set<String> nomesResolvidos = new HashSet<>();
        for (String nome : nomesTmdb) {
            nomesResolvidos.addAll(MAPEAMENTOS_ESPECIAIS.getOrDefault(nome, List.of(nome)));
        }
        return new HashSet<>(generoRepository.findByNomeIn(nomesResolvidos));
    }
}

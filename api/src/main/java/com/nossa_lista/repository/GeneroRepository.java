package com.nossa_lista.repository;

import com.nossa_lista.domain.Genero;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Collection;
import java.util.List;

public interface GeneroRepository extends JpaRepository<Genero, Long> {
    /**
     * Usado por GeneroService.resolverConhecidos - nomes que não baterem com
     * nenhuma linha simplesmente não aparecem no resultado (vocabulário é
     * fechado, não cria gênero novo em runtime).
     */
    List<Genero> findByNomeIn(Collection<String> nomes);
}

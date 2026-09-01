package com.nossa_lista.repository;

import com.nossa_lista.domain.MembroLista;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface MembroListaRepository extends JpaRepository<MembroLista, Long> {
    Optional<MembroLista> findByUsuarioId(Long usuarioId);

    boolean existsByUsuarioId(Long usuarioId);

    boolean existsByListaIdAndUsuarioId(Long listaId, Long usuarioId);

    List<MembroLista> findByListaId(Long listaId);

    long countByListaId(Long listaId);
}

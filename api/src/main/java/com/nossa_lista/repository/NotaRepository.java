package com.nossa_lista.repository;

import com.nossa_lista.domain.Nota;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface NotaRepository extends JpaRepository<Nota, Long> {
    Optional<Nota> findByMidiaIdAndUsuarioId(Long midiaId, Long usuarioId);

    List<Nota> findByMidiaId(Long midiaId);
}

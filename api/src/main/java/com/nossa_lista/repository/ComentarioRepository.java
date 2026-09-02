package com.nossa_lista.repository;

import com.nossa_lista.domain.Comentario;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface ComentarioRepository extends JpaRepository<Comentario, Long> {
    List<Comentario> findByMidiaIdOrderByCriadoEmAsc(Long midiaId);
}

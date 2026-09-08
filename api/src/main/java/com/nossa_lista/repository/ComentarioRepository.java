package com.nossa_lista.repository;

import com.nossa_lista.domain.Comentario;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;

public interface ComentarioRepository extends JpaRepository<Comentario, Long> {
    @Query("select c from Comentario c join fetch c.usuario where c.midia.id = :midiaId order by c.criadoEm asc")
    List<Comentario> findByMidiaIdOrderByCriadoEmAsc(@Param("midiaId") Long midiaId);
}

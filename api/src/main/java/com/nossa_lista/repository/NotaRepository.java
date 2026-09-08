package com.nossa_lista.repository;

import com.nossa_lista.domain.Nota;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

public interface NotaRepository extends JpaRepository<Nota, Long> {
    @Query("select n from Nota n join fetch n.usuario where n.midia.id = :midiaId and n.usuario.id = :usuarioId")
    Optional<Nota> findByMidiaIdAndUsuarioId(@Param("midiaId") Long midiaId, @Param("usuarioId") Long usuarioId);

    @Query("select n from Nota n join fetch n.usuario where n.midia.id = :midiaId")
    List<Nota> findByMidiaId(@Param("midiaId") Long midiaId);
}

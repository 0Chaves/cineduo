package com.nossa_lista.repository;

import com.nossa_lista.domain.Lista;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.Optional;

public interface ListaRepository extends JpaRepository<Lista, Long> {
    /**
     * Join fetch de criadoPor: com open-in-view desabilitado, a sessão fecha
     * ao fim da transação e o proxy lazy precisa estar inicializado antes de
     * o Controller montar o DTO (ex: ListaController.entrar).
     */
    @Query("select l from Lista l join fetch l.criadoPor where l.codigoConvite = :codigoConvite")
    Optional<Lista> findByCodigoConviteComCriadoPor(@Param("codigoConvite") String codigoConvite);

    boolean existsByCodigoConvite(String codigoConvite);
}

package com.nossa_lista.repository;

import com.nossa_lista.domain.MembroLista;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

public interface MembroListaRepository extends JpaRepository<MembroLista, Long> {
    Optional<MembroLista> findByUsuarioId(Long usuarioId);

    /**
     * Carrega lista e criadoPor via join fetch: com open-in-view desabilitado,
     * a sessão do Hibernate fecha ao fim da transação, então os proxies lazy
     * precisam estar inicializados antes de o Controller montar o DTO.
     */
    @Query("select m from MembroLista m join fetch m.lista l join fetch l.criadoPor where m.usuario.id = :usuarioId")
    Optional<MembroLista> findByUsuarioIdComLista(@Param("usuarioId") Long usuarioId);

    boolean existsByUsuarioId(Long usuarioId);

    boolean existsByListaIdAndUsuarioId(Long listaId, Long usuarioId);

    List<MembroLista> findByListaId(Long listaId);

    @Query("select m from MembroLista m join fetch m.usuario where m.lista.id = :listaId")
    List<MembroLista> findByListaIdComUsuario(@Param("listaId") Long listaId);

    long countByListaId(Long listaId);
}

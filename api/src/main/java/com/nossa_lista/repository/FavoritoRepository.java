package com.nossa_lista.repository;

import com.nossa_lista.domain.Favorito;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;

public interface FavoritoRepository extends JpaRepository<Favorito, Long> {
    /**
     * Join fetch de midia: com open-in-view desabilitado, a sessão fecha ao
     * fim da transação e o proxy lazy precisa estar inicializado antes de o
     * Controller montar o DTO.
     */
    @Query("select f from Favorito f join fetch f.midia where f.usuario.id = :usuarioId order by f.criadoEm asc")
    List<Favorito> findByUsuarioIdOrderByCriadoEmAsc(@Param("usuarioId") Long usuarioId);

    boolean existsByMidiaIdAndUsuarioId(Long midiaId, Long usuarioId);
}

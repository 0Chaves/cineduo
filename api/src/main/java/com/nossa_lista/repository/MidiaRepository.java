package com.nossa_lista.repository;

import com.nossa_lista.domain.Midia;
import com.nossa_lista.enums.OrigemMidia;
import com.nossa_lista.enums.StatusMidia;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

public interface MidiaRepository extends JpaRepository<Midia, Long> {
    List<Midia> findByListaIdOrderByCriadoEmDesc(Long listaId);

    List<Midia> findByListaIdAndStatusOrderByCriadoEmDesc(Long listaId, StatusMidia status);

    /**
     * Variantes com join fetch de adicionadoPor: com open-in-view desabilitado,
     * a sessão fecha ao fim da transação e o proxy lazy precisa estar
     * inicializado antes de o Controller montar o DTO.
     */
    @Query("select m from Midia m join fetch m.adicionadoPor where m.id = :id")
    Optional<Midia> findByIdComAdicionadoPor(@Param("id") Long id);

    @Query("select m from Midia m join fetch m.adicionadoPor where m.lista.id = :listaId order by m.criadoEm desc")
    List<Midia> findByListaIdComAdicionadoPorOrderByCriadoEmDesc(@Param("listaId") Long listaId);

    @Query("select m from Midia m join fetch m.adicionadoPor where m.lista.id = :listaId and m.status = :status order by m.criadoEm desc")
    List<Midia> findByListaIdAndStatusComAdicionadoPorOrderByCriadoEmDesc(@Param("listaId") Long listaId, @Param("status") StatusMidia status);

    boolean existsByListaIdAndOrigemAndIdExterno(Long listaId, OrigemMidia origem, String idExterno);
}

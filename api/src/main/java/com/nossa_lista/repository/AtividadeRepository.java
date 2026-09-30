package com.nossa_lista.repository;

import com.nossa_lista.domain.Atividade;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;

public interface AtividadeRepository extends JpaRepository<Atividade, Long> {
    /**
     * Join fetch de usuario: com open-in-view desabilitado, a sessão fecha ao
     * fim da transação e o proxy lazy precisa estar inicializado antes de o
     * Controller montar o DTO.
     */
    @Query("select a from Atividade a join fetch a.usuario where a.lista.id = :listaId order by a.criadoEm desc")
    List<Atividade> findByListaIdComUsuarioOrderByCriadoEmDesc(@Param("listaId") Long listaId);
}

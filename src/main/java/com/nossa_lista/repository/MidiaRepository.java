package com.nossa_lista.repository;

import com.nossa_lista.domain.Midia;
import com.nossa_lista.enums.OrigemMidia;
import com.nossa_lista.enums.StatusMidia;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface MidiaRepository extends JpaRepository<Midia, Long> {
    List<Midia> findByListaIdOrderByCriadoEmDesc(Long listaId);

    List<Midia> findByListaIdAndStatusOrderByCriadoEmDesc(Long listaId, StatusMidia status);

    boolean existsByListaIdAndOrigemAndIdExterno(Long listaId, OrigemMidia origem, String idExterno);
}

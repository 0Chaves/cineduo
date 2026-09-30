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

    /**
     * Escopado por lista, não só por mídia: como Midia agora é compartilhada
     * entre listas, filtrar só por midiaId vazaria a nota de um casal pro
     * outro que também tem o mesmo título. Todo usuário pertence a exatamente
     * uma lista pra sempre (sem endpoint de "sair"), então esse filtro é estável.
     */
    @Query("select n from Nota n join fetch n.usuario where n.midia.id = :midiaId " +
           "and n.usuario.id in (select mb.usuario.id from MembroLista mb where mb.lista.id = :listaId)")
    List<Nota> findByMidiaIdAndListaId(@Param("midiaId") Long midiaId, @Param("listaId") Long listaId);
}

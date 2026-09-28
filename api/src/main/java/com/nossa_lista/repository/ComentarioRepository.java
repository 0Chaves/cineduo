package com.nossa_lista.repository;

import com.nossa_lista.domain.Comentario;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;

public interface ComentarioRepository extends JpaRepository<Comentario, Long> {
    /**
     * Escopado por lista, não só por mídia: como Midia agora é compartilhada
     * entre listas, filtrar só por midiaId vazaria o comentário de um casal
     * pro outro que também tem o mesmo título. Todo usuário pertence a
     * exatamente uma lista pra sempre (sem endpoint de "sair"), então esse
     * filtro é estável.
     */
    @Query("select c from Comentario c join fetch c.usuario where c.midia.id = :midiaId " +
           "and c.usuario.id in (select mb.usuario.id from MembroLista mb where mb.lista.id = :listaId) " +
           "order by c.criadoEm asc")
    List<Comentario> findByMidiaIdAndListaIdOrderByCriadoEmAsc(@Param("midiaId") Long midiaId, @Param("listaId") Long listaId);
}

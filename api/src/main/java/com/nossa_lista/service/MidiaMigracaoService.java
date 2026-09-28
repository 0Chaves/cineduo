package com.nossa_lista.service;

import com.nossa_lista.dto.BackfillAssociacoesResponseDTO;
import com.nossa_lista.dto.MigracaoCatalogoResponseDTO;
import com.nossa_lista.dto.MigracaoErroDTO;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

import java.sql.Timestamp;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

/**
 * Migração administrativa de uso único (ver AdminController e a migration
 * V12 pra ordem exata de rollout em produção):
 *   1. backfillAssociacoes() - cria MidiaLista pra cada Midia hoje existente,
 *      sem deduplicar ainda (idempotente, seguro rodar mais de uma vez).
 *   2. mesclarDuplicatas() - agrupa Midia por (origem, idExterno, tipo),
 *      reponta o que referenciava a duplicata pra uma mídia canônica, migra
 *      progresso de episódio, e apaga a duplicata.
 *
 * Implementado com SQL direto (JdbcTemplate), não JPA: as entidades Midia/
 * Episodio já refletem o schema NOVO (sem lista/status/adicionadoPor em
 * Midia, sem assistido/dataAssistido em Episodio) - as colunas antigas que
 * este código precisa ler só existem fisicamente até a migration de limpeza
 * rodar, e a entidade Java não as mapeia mais. Uma ferramenta de migração
 * única também se beneficia de SQL auditável e explícito, sem a indireção do ORM.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class MidiaMigracaoService {

    private final JdbcTemplate jdbc;
    private final PlatformTransactionManager transactionManager;

    public BackfillAssociacoesResponseDTO backfillAssociacoes() {
        Integer totalMidias = jdbc.queryForObject("select count(*) from midias", Integer.class);
        int criadas = jdbc.update("""
                insert into midias_lista (lista_id, midia_id, status, data_assistido, adicionado_por, criado_em)
                select m.lista_id, m.id, m.status, m.data_assistido, m.adicionado_por, m.criado_em
                from midias m
                where m.lista_id is not null
                  and not exists (select 1 from midias_lista ml where ml.midia_id = m.id and ml.lista_id = m.lista_id)
                """);
        return new BackfillAssociacoesResponseDTO(totalMidias == null ? 0 : totalMidias, criadas);
    }

    /**
     * `simulacao=true` roda a lógica de verdade dentro de uma transação e
     * força rollback no final em vez de manter uma implementação em paralelo
     * só pra preview - garante que o relatório do preview é fiel ao que a
     * execução real faria.
     */
    public MigracaoCatalogoResponseDTO mesclarDuplicatas(boolean simulacao) {
        TransactionTemplate tx = new TransactionTemplate(transactionManager);
        MigracaoCatalogoResponseDTO resultado = tx.execute(status -> {
            MigracaoCatalogoResponseDTO r = executarMerge();
            if (simulacao) {
                status.setRollbackOnly();
            }
            return r;
        });
        return new MigracaoCatalogoResponseDTO(simulacao, resultado.midiasAntes(), resultado.gruposDuplicados(),
                resultado.midiasRemovidas(), resultado.registrosRepontados(), resultado.progressosDeEpisodioMigrados(),
                resultado.erros());
    }

    private MigracaoCatalogoResponseDTO executarMerge() {
        List<Map<String, Object>> midias = jdbc.queryForList(
                "select id, origem, tipo, id_externo, criado_em from midias where origem <> 'MANUAL' and id_externo is not null");

        // Chave (origem, idExterno, tipo): origem+idExterno sozinhos não bastam
        // porque o TMDB usa espaços de id numéricos independentes pra filme e
        // série, que podem colidir em valor.
        Map<String, List<Map<String, Object>>> grupos = midias.stream()
                .collect(Collectors.groupingBy(m -> m.get("origem") + "|" + m.get("id_externo") + "|" + m.get("tipo")));

        int midiasRemovidas = 0;
        int registrosRepontados = 0;
        int progressosMigrados = 0;
        int gruposDuplicados = 0;
        List<MigracaoErroDTO> erros = new ArrayList<>();

        for (List<Map<String, Object>> grupo : grupos.values()) {
            if (grupo.size() < 2) {
                continue;
            }
            gruposDuplicados++;
            grupo.sort(Comparator.comparing(m -> (Timestamp) m.get("criado_em")));
            Map<String, Object> canonico = grupo.get(0);
            Long canonicoId = (Long) canonico.get("id");

            for (Map<String, Object> dup : grupo.subList(1, grupo.size())) {
                Long dupId = (Long) dup.get("id");
                try {
                    List<Long> listaIds = jdbc.queryForList("select lista_id from midias_lista where midia_id = ?", Long.class, dupId);
                    progressosMigrados += reconciliarEpisodios(dupId, canonicoId, listaIds);
                    registrosRepontados += repontar(dupId, canonicoId);
                    jdbc.update("delete from temporadas where midia_id = ?", dupId); // cascata cuida de episodios/episodios_assistidos
                    jdbc.update("delete from midias where id = ?", dupId);
                    midiasRemovidas++;
                } catch (Exception e) {
                    log.warn("Falha ao mesclar mídia duplicada {} -> {}: {}", dupId, canonicoId, e.getMessage());
                    erros.add(new MigracaoErroDTO((String) canonico.get("origem"), (String) canonico.get("id_externo"),
                            (String) canonico.get("tipo"), e.getMessage()));
                }
            }
        }

        return new MigracaoCatalogoResponseDTO(false, midias.size(), gruposDuplicados, midiasRemovidas, registrosRepontados,
                progressosMigrados, erros);
    }

    private int repontar(Long dupId, Long canonicoId) {
        int n = 0;
        n += jdbc.update("update midias_lista set midia_id = ? where midia_id = ?", canonicoId, dupId);
        n += jdbc.update("update notas set id_midia = ? where id_midia = ?", canonicoId, dupId);
        n += jdbc.update("update comentarios set id_midia = ? where id_midia = ?", canonicoId, dupId);
        n += jdbc.update("update favoritos set id_midia = ? where id_midia = ?", canonicoId, dupId);
        return n;
    }

    /**
     * Casa episódios assistidos=true da duplicata com o episódio de mesmo
     * número (temporada.numero + episodio.numero) na mídia canônica, e cria
     * EpisodioAssistido pra cada lista que tinha a duplicata. Se a canônica
     * ainda não sincronizou aquela temporada/episódio, pula sem erro - a
     * sincronização sob demanda cobre isso na próxima vez que alguém abrir o
     * título (sem progresso herdado nesse caso raro, mas sem quebrar a migração).
     */
    private int reconciliarEpisodios(Long dupId, Long canonicoId, List<Long> listaIds) {
        if (listaIds.isEmpty()) {
            return 0;
        }
        List<Map<String, Object>> assistidosDup = jdbc.queryForList("""
                select e.numero as ep_numero, t.numero as temp_numero, e.data_assistido
                from episodios e join temporadas t on t.id = e.temporada_id
                where t.midia_id = ? and e.assistido = true
                """, dupId);
        if (assistidosDup.isEmpty()) {
            return 0;
        }

        int migrados = 0;
        for (Map<String, Object> ep : assistidosDup) {
            List<Long> episodioCanonico = jdbc.queryForList("""
                    select e.id from episodios e join temporadas t on t.id = e.temporada_id
                    where t.midia_id = ? and t.numero = ? and e.numero = ?
                    """, Long.class, canonicoId, ep.get("temp_numero"), ep.get("ep_numero"));
            if (episodioCanonico.isEmpty()) {
                continue;
            }
            Long episodioCanonicoId = episodioCanonico.get(0);
            for (Long listaId : listaIds) {
                jdbc.update("""
                        insert into episodios_assistidos (lista_id, episodio_id, data_assistido)
                        values (?, ?, ?)
                        on conflict (lista_id, episodio_id) do nothing
                        """, listaId, episodioCanonicoId, ep.get("data_assistido"));
                migrados++;
            }
        }
        return migrados;
    }
}

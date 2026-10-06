package com.nossa_lista.domain;

import com.nossa_lista.enums.StatusMidia;
import com.nossa_lista.enums.TipoAtividade;
import jakarta.persistence.*;
import lombok.*;

import java.time.LocalDateTime;
import java.time.ZoneOffset;

/**
 * Registro de uma ação relevante feita por um membro da lista (mídia
 * adicionada/removida/movida, comentário novo), usado para montar o feed da
 * aba "Atividades". O título da mídia (e o texto do comentário, quando for o
 * caso) são guardados como snapshot em vez de FK, porque mídias e comentários
 * são hard-deleted - sem isso, remover uma mídia apagaria também o rastro da
 * atividade que a removeu.
 */
@Entity
@NoArgsConstructor
@AllArgsConstructor
@Getter
@Setter
@Builder
@EqualsAndHashCode(of = "id")
@Table(name = "atividades")
public class Atividade {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "lista_id", nullable = false)
    private Lista lista;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "usuario_id", nullable = false)
    private Usuario usuario;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false)
    private TipoAtividade tipo;

    @Column(name = "midia_titulo", nullable = false)
    private String midiaTitulo;

    /**
     * Id da mídia no momento em que a atividade foi criada, pro frontend
     * poder levar o usuário até a página dela. Sem FK (ver javadoc da classe)
     * e nulo de propósito quando a mídia não existe mais no mesmo instante
     * (MIDIA_REMOVIDA) ou em atividades anteriores a esta coluna.
     */
    @Column(name = "midia_id")
    private Long midiaId;

    @Column(name = "comentario_texto", columnDefinition = "TEXT")
    private String comentarioTexto;

    @Enumerated(EnumType.STRING)
    @Column(name = "status_novo")
    private StatusMidia statusNovo;

    @Column(name = "criado_em", updatable = false)
    private LocalDateTime criadoEm;

    @PrePersist
    protected void onCreate() {
        // UTC (não o fuso do servidor): é o único registro de data do app usado
        // para calcular tempo relativo ("há 5min"), então o front-end precisa
        // poder tratar esse valor como um instante absoluto, não como a hora
        // local de um fuso desconhecido.
        this.criadoEm = LocalDateTime.now(ZoneOffset.UTC);
    }
}

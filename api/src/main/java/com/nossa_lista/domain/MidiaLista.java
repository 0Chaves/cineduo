package com.nossa_lista.domain;

import com.nossa_lista.enums.StatusMidia;
import jakarta.persistence.*;
import lombok.*;

import java.time.LocalDateTime;

/**
 * Associação entre uma Midia (conteúdo compartilhado) e uma Lista: guarda o
 * que antes vivia direto em Midia e é, na verdade, por lista - status, data
 * assistida e quem adicionou. Mirror de MembroLista (Lista<->Usuario), agora
 * para Lista<->Midia. É por aqui que passa toda checagem de permissão da área
 * de mídia (ver MidiaService.buscarComPermissao).
 */
@Entity
@NoArgsConstructor
@AllArgsConstructor
@Getter
@Setter
@Builder
@EqualsAndHashCode(of = "id")
@Table(name = "midias_lista")
public class MidiaLista {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "lista_id", nullable = false)
    private Lista lista;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "midia_id", nullable = false)
    private Midia midia;

    @Builder.Default
    @Enumerated(EnumType.STRING)
    @Column(nullable = false)
    private StatusMidia status = StatusMidia.FILA;

    @Column(name = "data_assistido")
    private LocalDateTime dataAssistido;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "adicionado_por", nullable = false)
    private Usuario adicionadoPor;

    /** Quando ESTA lista adicionou a mídia - usado na ordenação "adicionados recentemente". */
    @Column(name = "criado_em", updatable = false)
    private LocalDateTime criadoEm;

    @PrePersist
    protected void onCreate() {
        this.criadoEm = LocalDateTime.now();
    }
}

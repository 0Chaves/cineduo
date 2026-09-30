package com.nossa_lista.domain;

import jakarta.persistence.*;
import lombok.*;

import java.time.LocalDateTime;

@Entity
@NoArgsConstructor
@AllArgsConstructor
@Getter
@Setter
@Builder
@EqualsAndHashCode(of = "id")
@Table(name = "membros_lista")
public class MembroLista {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "lista_id", nullable = false)
    private Lista lista;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "usuario_id", nullable = false)
    private Usuario usuario;

    /**
     * 1 (criador) ou 2 (quem entra com o código) - UNIQUE(lista_id, vaga) no
     * banco é o que de fato impede uma lista de passar de 2 membros, mesmo
     * sob duas entradas concorrentes (ver ListaService.entrarNaLista).
     */
    @Column(nullable = false)
    private int vaga;

    @Column(name = "entrou_em", updatable = false)
    private LocalDateTime entrouEm;

    @PrePersist
    protected void onCreate() {
        this.entrouEm = LocalDateTime.now();
    }
}

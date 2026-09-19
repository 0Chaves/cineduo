package com.nossa_lista.domain;

import jakarta.persistence.*;
import lombok.*;

import java.time.LocalDate;
import java.time.LocalDateTime;

@Entity
@NoArgsConstructor
@AllArgsConstructor
@Getter
@Setter
@Builder
@EqualsAndHashCode(of = "id")
@Table(name = "episodios")
public class Episodio {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "temporada_id", nullable = false)
    private Temporada temporada;

    @Column(nullable = false)
    private int numero;

    private String titulo;

    @Column(name = "data_exibicao")
    private LocalDate dataExibicao;

    @Column(name = "duracao_minutos")
    private Integer duracaoMinutos;

    @Column(name = "capa_url", length = 500)
    private String capaUrl;

    @Builder.Default
    @Column(nullable = false)
    private boolean assistido = false;

    @Column(name = "data_assistido")
    private LocalDateTime dataAssistido;

    @Column(name = "criado_em", updatable = false)
    private LocalDateTime criadoEm;

    @PrePersist
    protected void onCreate() {
        this.criadoEm = LocalDateTime.now();
    }
}

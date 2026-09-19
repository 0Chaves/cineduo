package com.nossa_lista.domain;

import jakarta.persistence.*;
import lombok.*;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;

@Entity
@NoArgsConstructor
@AllArgsConstructor
@Getter
@Setter
@Builder
@EqualsAndHashCode(of = "id")
@Table(name = "temporadas")
public class Temporada {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "midia_id", nullable = false)
    private Midia midia;

    /** 0 = Especiais (convenção TMDB); 1..N = temporadas regulares. */
    @Column(nullable = false)
    private int numero;

    private String nome;

    @Builder.Default
    @OneToMany(mappedBy = "temporada", fetch = FetchType.LAZY)
    @OrderBy("numero ASC")
    private List<Episodio> episodios = new ArrayList<>();

    @Column(name = "criado_em", updatable = false)
    private LocalDateTime criadoEm;

    @PrePersist
    protected void onCreate() {
        this.criadoEm = LocalDateTime.now();
    }
}

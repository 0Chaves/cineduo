package com.nossa_lista.domain;

import jakarta.persistence.*;
import lombok.*;

import java.time.LocalDateTime;

/**
 * Marca que uma lista assistiu um episódio - existência da linha é o fato
 * (mesmo espírito de Favorito), não um boolean na entidade Episodio. Precisa
 * ser por lista (não direto em Episodio) porque Temporada/Episodio agora são
 * conteúdo compartilhado entre listas: sem isso, uma lista marcar um episódio
 * vazaria o progresso pra outra lista que tem a mesma série.
 */
@Entity
@NoArgsConstructor
@AllArgsConstructor
@Getter
@Setter
@Builder
@EqualsAndHashCode(of = "id")
@Table(name = "episodios_assistidos")
public class EpisodioAssistido {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "lista_id", nullable = false)
    private Lista lista;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "episodio_id", nullable = false)
    private Episodio episodio;

    @Column(name = "data_assistido")
    private LocalDateTime dataAssistido;

    @PrePersist
    protected void onCreate() {
        if (this.dataAssistido == null) {
            this.dataAssistido = LocalDateTime.now();
        }
    }
}

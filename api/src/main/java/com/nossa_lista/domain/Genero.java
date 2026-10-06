package com.nossa_lista.domain;

import jakarta.persistence.*;
import lombok.*;

/**
 * Vocabulário fechado, populado só via seed (migration V17) - não existe
 * criação em runtime (ver GeneroService.resolverConhecidos). `id` é
 * surrogate key nossa, não o id numérico do TMDB (ver motivação na migration).
 */
@Entity
@NoArgsConstructor
@AllArgsConstructor
@Getter
@Setter
@Builder
@EqualsAndHashCode(of = "id")
@Table(name = "generos")
public class Genero {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false, unique = true, length = 50)
    private String nome;
}

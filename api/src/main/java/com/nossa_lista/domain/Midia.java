package com.nossa_lista.domain;

import com.nossa_lista.enums.OrigemMidia;
import com.nossa_lista.enums.TipoMidia;
import jakarta.persistence.*;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import lombok.*;

import java.time.LocalDateTime;

/**
 * Só conteúdo (título, sinopse, capa, ano, duração) - uma única linha por
 * título, compartilhada entre todas as listas que o adicionaram. O que antes
 * era "por lista" aqui (status, dataAssistido, adicionadoPor) mora em
 * MidiaLista; ver MidiaLista para a associação mídia<->lista.
 */
@Entity
@NoArgsConstructor
@AllArgsConstructor
@Getter
@Setter
@Builder
@EqualsAndHashCode(of = "id")
@Table(name = "midias")
public class Midia {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @NotNull
    @Enumerated(EnumType.STRING)
    @Column(nullable = false)
    private TipoMidia tipo;

    @NotBlank(message = "O título não pode ser vazio")
    @Column(nullable = false)
    private String titulo;

    @Column(name = "titulo_original")
    private String tituloOriginal;

    @Column(columnDefinition = "TEXT")
    private String sinopse;

    @Column(name = "capa_url", length = 500)
    private String capaUrl;

    private Integer ano;

    @Column(name = "duracao_minutos")
    private Integer duracaoMinutos;

    @NotNull
    @Enumerated(EnumType.STRING)
    @Column(nullable = false)
    private OrigemMidia origem;

    @Column(name = "id_externo", length = 100)
    private String idExterno;

    /** Quando esta mídia foi descoberta pela primeira vez (por qualquer lista). */
    @Column(name = "criado_em", updatable = false)
    private LocalDateTime criadoEm;

    /** Última vez que o refresh administrativo comparou/atualizou o conteúdo com o provedor. */
    @Column(name = "atualizado_em")
    private LocalDateTime atualizadoEm;

    @PrePersist
    protected void onCreate() {
        this.criadoEm = LocalDateTime.now();
    }

    /** MANUAL nunca tem tracking de episódio; filme nunca tem, independente da origem. */
    public boolean suportaEpisodios() {
        return tipo != TipoMidia.FILME && origem != OrigemMidia.MANUAL;
    }
}

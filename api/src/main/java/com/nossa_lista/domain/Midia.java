package com.nossa_lista.domain;

import com.nossa_lista.enums.OrigemMidia;
import com.nossa_lista.enums.StatusMidia;
import com.nossa_lista.enums.TipoMidia;
import jakarta.persistence.*;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import lombok.*;

import java.time.LocalDateTime;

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

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "lista_id", nullable = false)
    private Lista lista;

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

    @Builder.Default
    @Enumerated(EnumType.STRING)
    @Column(nullable = false)
    private StatusMidia status = StatusMidia.FILA;

    @Column(name = "data_assistido")
    private LocalDateTime dataAssistido;

    @NotNull
    @Enumerated(EnumType.STRING)
    @Column(nullable = false)
    private OrigemMidia origem;

    @Column(name = "id_externo", length = 100)
    private String idExterno;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "adicionado_por", nullable = false)
    private Usuario adicionadoPor;

    @Column(name = "criado_em", updatable = false)
    private LocalDateTime criadoEm;

    @PrePersist
    protected void onCreate() {
        this.criadoEm = LocalDateTime.now();
    }

    /** MANUAL nunca tem tracking de episódio; filme nunca tem, independente da origem. */
    public boolean suportaEpisodios() {
        return tipo != TipoMidia.FILME && origem != OrigemMidia.MANUAL;
    }
}

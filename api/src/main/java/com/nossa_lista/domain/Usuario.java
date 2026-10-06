package com.nossa_lista.domain;

import com.fasterxml.jackson.annotation.JsonFormat;
import com.fasterxml.jackson.annotation.JsonProperty;
import com.nossa_lista.enums.UserRole;
import jakarta.persistence.*;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import lombok.*;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.userdetails.UserDetails;

import java.time.LocalDateTime;
import java.util.Collection;
import java.util.List;

@Entity
@NoArgsConstructor
@AllArgsConstructor
@Getter
@Setter
@Builder
@EqualsAndHashCode(of = "id")
@Table(name = "usuarios")
public class Usuario implements UserDetails {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @NotBlank(message = "O nome não pode ser vazio")
    @Column(nullable = false)
    private String nome;

    @NotBlank(message = "O email não pode ser vazio")
    @Email(message = "Formato de email inválido")
    @Column(nullable = false, unique = true, length = 255)
    private String email;

    @NotBlank(message = "A senha não pode ser vazia")
    @Column(nullable = false, columnDefinition = "TEXT")
    @JsonProperty(access = JsonProperty.Access.WRITE_ONLY)
    private String password;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false)
    private UserRole role;

    @Builder.Default
    @Column(nullable = false)
    private boolean ativo = true;

    @JsonFormat(shape = JsonFormat.Shape.STRING, pattern = "yyyy-MM-dd'T'HH:mm:ss")
    @Column(name = "criado_em", updatable = false)
    private LocalDateTime criadoEm;

    @Column(name = "avatar_url", length = 500)
    private String avatarUrl;

    /**
     * Vira false assim que o usuário cria ou entra numa lista pela primeira
     * vez (ver ListaService.criarLista/entrarNaLista). O frontend usa isso -
     * não o sucesso de uma chamada separada pra buscar a lista - pra decidir
     * se mostra a tela de criar/entrar em lista, evitando que uma falha
     * passageira de rede mostre essa tela pra quem já tem lista.
     */
    @Builder.Default
    @Column(name = "primeiro_login", nullable = false)
    private boolean primeiroLogin = true;

    @PrePersist
    protected void onCreate() {
        this.criadoEm = LocalDateTime.now();
    }

    // =========================================================================
    // MÉTODOS OBRIGATÓRIOS DO SPRING SECURITY (Interface UserDetails)
    // =========================================================================

    /**
     * Define as permissões baseadas no UserRole.
     * Necessário para a construção do token JWT e para bloqueio de rotas.
     */
    //TODO: Melhorar esta implementação em casos onde há mais roles
    @Override
    public Collection<? extends GrantedAuthority> getAuthorities() {
        if (this.role == UserRole.ADMIN) {
            return List.of(new SimpleGrantedAuthority("ROLE_ADMIN"), new SimpleGrantedAuthority("ROLE_USER"));
        } else {
            return List.of(new SimpleGrantedAuthority("ROLE_USER"));
        }
    }

    /**
     * O Spring usa "Username" como padrão, mas usamos o Email como credencial de login,
     * então este método (contrato do UserDetails) devolve o email, não o campo "nome"
     * (que é só o nome de exibição, sem garantia de ser único).
     */
    @Override
    public String getUsername() {
        return this.email;
    }

    @Override
    public String getPassword() {
        return this.password; // O Spring validará automaticamente se usar BCrypt
    }

    @Override
    public boolean isAccountNonExpired() {
        return true; // Conta não expira
    }

    @Override
    public boolean isAccountNonLocked() {
        return true; // Conta não bloqueia
    }

    @Override
    public boolean isCredentialsNonExpired() {
        return true; // Senha não expira
    }

    @Override
    public boolean isEnabled() {
        return this.ativo;
    }
}
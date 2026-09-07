package com.nossa_lista.repository;

import com.nossa_lista.domain.RefreshToken;
import com.nossa_lista.domain.Usuario;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface RefreshTokenRepository extends JpaRepository<RefreshToken, Long> {
    Optional<RefreshToken> findByTokenHash(String tokenHash);

    void deleteByUsuario(Usuario usuario);
}

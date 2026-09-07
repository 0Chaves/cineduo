package com.nossa_lista.service;

import com.nossa_lista.domain.RefreshToken;
import com.nossa_lista.domain.Usuario;
import com.nossa_lista.exception.TokenInvalidoException;
import com.nossa_lista.repository.RefreshTokenRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;

/**
 * Persistência e ciclo de vida dos refresh tokens - complementa o TokenService
 * (que só cuida da criptografia) com a parte de "quem tem qual token válido".
 * Cada refresh token é de uso único: toda renovação bem-sucedida apaga o
 * token usado e emite um novo (rotação), então um token roubado só serve até
 * a próxima renovação legítima do dono - depois disso, ambas as partes
 * passam a ter um token que o servidor já não reconhece.
 */
@Service
@RequiredArgsConstructor
public class RefreshTokenService {

    private final RefreshTokenRepository refreshTokenRepository;
    private final TokenService tokenService;

    @Transactional
    public String gerar(Usuario usuario) {
        String bruto = tokenService.gerarRefreshTokenBruto();
        RefreshToken entidade = RefreshToken.builder()
                .usuario(usuario)
                .tokenHash(tokenService.hash(bruto))
                .expiraEm(tokenService.dataExpiracaoRefresh())
                .build();
        refreshTokenRepository.save(entidade);
        return bruto;
    }

    /**
     * Valida e imediatamente invalida (rotaciona) o refresh token informado,
     * devolvendo o usuário dono dele para que um novo par de tokens seja
     * emitido. Lança se o token não existir ou já tiver expirado.
     */
    @Transactional
    public Usuario consumir(String bruto) {
        RefreshToken entidade = refreshTokenRepository.findByTokenHash(tokenService.hash(bruto))
                .orElseThrow(() -> new TokenInvalidoException("Refresh token inválido.", null));
        refreshTokenRepository.delete(entidade);
        if (entidade.getExpiraEm().isBefore(Instant.now())) {
            throw new TokenInvalidoException("Refresh token expirado.", null);
        }
        return entidade.getUsuario();
    }

    /** Usado no logout - melhor esforço, não é erro se o token já não existir. */
    @Transactional
    public void revogar(String bruto) {
        refreshTokenRepository.findByTokenHash(tokenService.hash(bruto))
                .ifPresent(refreshTokenRepository::delete);
    }
}

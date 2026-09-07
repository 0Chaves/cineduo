package com.nossa_lista.service;

import com.auth0.jwt.JWT;
import com.auth0.jwt.algorithms.Algorithm;
import com.auth0.jwt.exceptions.JWTCreationException;
import com.auth0.jwt.exceptions.JWTVerificationException;
import com.nossa_lista.domain.Usuario;
import com.nossa_lista.exception.TokenInvalidoException;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.Base64;
import java.util.HexFormat;

@Service
public class TokenService {

    private static final String ISSUER = "nossa-lista-api";
    private static final SecureRandom RANDOM = new SecureRandom();

    @Value("${api.security.token.secret}")
    private String secret;

    public String gerarToken(Usuario usuario) {
        try {
            Algorithm algorithm = Algorithm.HMAC256(secret);
            return JWT.create()
                    .withIssuer(ISSUER)
                    .withSubject(usuario.getUsername()) // email, ver Usuario#getUsername
                    .withExpiresAt(dataExpiracaoAcesso())
                    .sign(algorithm);
        } catch (JWTCreationException exception) {
            throw new RuntimeException("Erro ao gerar token", exception);
        }
    }

    /**
     * Valor bruto (não hasheado) de um refresh token: alta entropia e opaco
     * (não é um JWT, não carrega claims) - serve só como chave de busca para
     * a linha correspondente em refresh_tokens.
     */
    public String gerarRefreshTokenBruto() {
        byte[] bytes = new byte[32];
        RANDOM.nextBytes(bytes);
        return Base64.getUrlEncoder().withoutPadding().encodeToString(bytes);
    }

    /**
     * SHA-256 simples (sem sal/custo, diferente do hash de senha): o valor de
     * entrada já é um token de 256 bits gerado por SecureRandom, não uma
     * senha de baixa entropia escolhida por humano, então não há superfície
     * de força bruta a se defender aqui.
     */
    public String hash(String valorBruto) {
        try {
            MessageDigest digest = MessageDigest.getInstance("SHA-256");
            return HexFormat.of().formatHex(digest.digest(valorBruto.getBytes(StandardCharsets.UTF_8)));
        } catch (NoSuchAlgorithmException exception) {
            throw new IllegalStateException("SHA-256 indisponível", exception);
        }
    }

    public Instant dataExpiracaoRefresh() {
        return Instant.now().plus(30, ChronoUnit.DAYS);
    }

    /**
     * Devolve o subject (email) do token se válido, ou lança TokenInvalidoException.
     * Lançar em vez de devolver "" força o chamador a tratar explicitamente a falha.
     */
    public String validarToken(String token) {
        try {
            Algorithm algorithm = Algorithm.HMAC256(secret);
            return JWT.require(algorithm)
                    .withIssuer(ISSUER)
                    .build()
                    .verify(token)
                    .getSubject();
        } catch (JWTVerificationException exception) {
            throw new TokenInvalidoException("Token JWT inválido ou expirado", exception);
        }
    }

    /**
     * Curta de propósito - a sessão longa agora vem do refresh token (30
     * dias, rotacionado a cada uso); o access token só precisa viver o
     * suficiente para não forçar uma renovação a cada requisição.
     */
    private Instant dataExpiracaoAcesso() {
        return Instant.now().plus(1, ChronoUnit.HOURS);
    }
}

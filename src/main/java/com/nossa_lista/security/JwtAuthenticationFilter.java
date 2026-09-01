package com.nossa_lista.security;

import com.nossa_lista.service.TokenService;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpHeaders;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.security.web.authentication.WebAuthenticationDetailsSource;
import org.springframework.stereotype.Component;
import org.springframework.util.StringUtils;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;

/**
 * Autentica a requisição a partir do header "Authorization: Bearer <token>".
 *
 * Qualquer falha (token inválido/expirado, usuário não encontrado) é engolida de
 * propósito: este filtro roda antes do ExceptionTranslationFilter na cadeia do
 * Spring Security, então uma exceção que escapasse daqui iria direto para o
 * container servlet (500 cru) em vez de virar o 401 JSON tratado pelo
 * JsonAuthenticationEntryPoint. Deixar a requisição seguir anônima faz o
 * AuthorizationFilter mais adiante rejeitar normalmente rotas protegidas.
 */
@Component
@RequiredArgsConstructor
public class JwtAuthenticationFilter extends OncePerRequestFilter {

    private final TokenService tokenService;
    private final UsuarioDetailsService usuarioDetailsService;

    @Override
    protected void doFilterInternal(HttpServletRequest request, HttpServletResponse response, FilterChain filterChain)
            throws ServletException, IOException {
        String header = request.getHeader(HttpHeaders.AUTHORIZATION);

        if (StringUtils.hasText(header) && header.startsWith("Bearer ")) {
            try {
                String email = tokenService.validarToken(header.substring(7));
                UserDetails usuario = usuarioDetailsService.loadUserByUsername(email);

                if (usuario.isEnabled()) {
                    var authentication = UsernamePasswordAuthenticationToken.authenticated(
                            usuario, null, usuario.getAuthorities());
                    authentication.setDetails(new WebAuthenticationDetailsSource().buildDetails(request));
                    SecurityContextHolder.getContext().setAuthentication(authentication);
                }
                // se !isEnabled(): não autentica, a requisição segue anônima e é
                // rejeitada mais adiante como 401 pelo JsonAuthenticationEntryPoint.
            } catch (RuntimeException ex) {
                SecurityContextHolder.clearContext();
            }
        }

        filterChain.doFilter(request, response);
    }
}

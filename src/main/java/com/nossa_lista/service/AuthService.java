package com.nossa_lista.service;

import com.nossa_lista.domain.Usuario;
import com.nossa_lista.dto.AuthResponseDTO;
import com.nossa_lista.dto.CadastroRequestDTO;
import com.nossa_lista.dto.LoginRequestDTO;
import com.nossa_lista.dto.UsuarioResponseDTO;
import com.nossa_lista.enums.UserRole;
import com.nossa_lista.exception.EmailJaCadastradoException;
import com.nossa_lista.repository.UsuarioRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.security.authentication.AuthenticationManager;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class AuthService {

    private final UsuarioRepository usuarioRepository;
    private final PasswordEncoder passwordEncoder;
    private final AuthenticationManager authenticationManager;
    private final TokenService tokenService;

    @Transactional
    public AuthResponseDTO registrar(CadastroRequestDTO dto) {
        if (usuarioRepository.existsByEmail(dto.email())) {
            throw new EmailJaCadastradoException(dto.email());
        }

        Usuario usuario = Usuario.builder()
                .nome(dto.nome())
                .email(dto.email())
                .password(passwordEncoder.encode(dto.password()))
                .role(UserRole.USER)
                .build(); // ativo = true via @Builder.Default

        usuario = usuarioRepository.save(usuario);

        return new AuthResponseDTO(tokenService.gerarToken(usuario), UsuarioResponseDTO.from(usuario));
    }

    public AuthResponseDTO login(LoginRequestDTO dto) {
        // Se o usuário estiver inativo, o AuthenticationManager já lança DisabledException
        // automaticamente (checagem padrão do Spring Security), sem precisar ser refeita aqui.
        Authentication auth = authenticationManager.authenticate(
                UsernamePasswordAuthenticationToken.unauthenticated(dto.email(), dto.password())
        );

        Usuario usuario = (Usuario) auth.getPrincipal();
        return new AuthResponseDTO(tokenService.gerarToken(usuario), UsuarioResponseDTO.from(usuario));
    }
}

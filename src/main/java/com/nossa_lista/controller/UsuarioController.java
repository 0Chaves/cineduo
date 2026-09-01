package com.nossa_lista.controller;

import com.nossa_lista.domain.Usuario;
import com.nossa_lista.dto.UsuarioResponseDTO;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/usuario")
public class UsuarioController {

    @GetMapping("/me")
    public UsuarioResponseDTO me(@AuthenticationPrincipal Usuario usuarioAtual) {
        return UsuarioResponseDTO.from(usuarioAtual);
    }
}

package com.nossa_lista.controller;

import com.nossa_lista.domain.Usuario;
import com.nossa_lista.dto.UsuarioResponseDTO;
import com.nossa_lista.service.UsuarioService;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

@RestController
@RequestMapping("/usuario")
@RequiredArgsConstructor
public class UsuarioController {

    private final UsuarioService usuarioService;

    @GetMapping("/me")
    public UsuarioResponseDTO me(@AuthenticationPrincipal Usuario usuarioAtual) {
        return UsuarioResponseDTO.from(usuarioAtual);
    }

    @PostMapping("/me/avatar")
    public UsuarioResponseDTO atualizarAvatar(@AuthenticationPrincipal Usuario usuarioAtual, @RequestParam("arquivo") MultipartFile arquivo) {
        return UsuarioResponseDTO.from(usuarioService.atualizarAvatar(usuarioAtual, arquivo));
    }
}

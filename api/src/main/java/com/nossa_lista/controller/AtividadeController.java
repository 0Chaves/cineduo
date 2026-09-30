package com.nossa_lista.controller;

import com.nossa_lista.domain.Usuario;
import com.nossa_lista.dto.AtividadeResponseDTO;
import com.nossa_lista.service.AtividadeService;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/atividades")
@RequiredArgsConstructor
public class AtividadeController {

    private final AtividadeService atividadeService;

    @GetMapping
    public List<AtividadeResponseDTO> listar(@AuthenticationPrincipal Usuario usuarioAtual) {
        return atividadeService.listar(usuarioAtual).stream().map(AtividadeResponseDTO::from).toList();
    }
}

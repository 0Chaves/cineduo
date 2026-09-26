package com.nossa_lista.controller;

import com.nossa_lista.domain.Favorito;
import com.nossa_lista.domain.Usuario;
import com.nossa_lista.dto.FavoritoRequestDTO;
import com.nossa_lista.dto.FavoritoResponseDTO;
import com.nossa_lista.service.FavoritoService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/favoritos")
@RequiredArgsConstructor
public class FavoritoController {

    private final FavoritoService favoritoService;

    @GetMapping
    public List<FavoritoResponseDTO> listar(@AuthenticationPrincipal Usuario usuarioAtual) {
        return favoritoService.listar(usuarioAtual).stream().map(FavoritoResponseDTO::from).toList();
    }

    @PostMapping
    public ResponseEntity<FavoritoResponseDTO> adicionar(@Valid @RequestBody FavoritoRequestDTO dto,
                                                           @AuthenticationPrincipal Usuario usuarioAtual) {
        Favorito favorito = favoritoService.adicionar(dto.midiaId(), usuarioAtual);
        return ResponseEntity.status(HttpStatus.CREATED).body(FavoritoResponseDTO.from(favorito));
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> remover(@PathVariable Long id, @AuthenticationPrincipal Usuario usuarioAtual) {
        favoritoService.remover(id, usuarioAtual);
        return ResponseEntity.noContent().build();
    }
}

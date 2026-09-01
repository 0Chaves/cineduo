package com.nossa_lista.controller;

import com.nossa_lista.domain.Lista;
import com.nossa_lista.domain.Usuario;
import com.nossa_lista.dto.EntrarListaRequestDTO;
import com.nossa_lista.dto.ListaCreateRequestDTO;
import com.nossa_lista.dto.ListaResponseDTO;
import com.nossa_lista.service.ListaService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/listas")
@RequiredArgsConstructor
public class ListaController {

    private final ListaService listaService;

    @PostMapping
    public ResponseEntity<ListaResponseDTO> criar(@Valid @RequestBody ListaCreateRequestDTO dto,
                                                    @AuthenticationPrincipal Usuario usuarioAtual) {
        Lista lista = listaService.criarLista(dto.nome(), usuarioAtual);
        return ResponseEntity.status(HttpStatus.CREATED).body(paraDTO(lista));
    }

    @PostMapping("/entrar")
    public ResponseEntity<ListaResponseDTO> entrar(@Valid @RequestBody EntrarListaRequestDTO dto,
                                                     @AuthenticationPrincipal Usuario usuarioAtual) {
        Lista lista = listaService.entrarNaLista(dto.codigoConvite(), usuarioAtual);
        return ResponseEntity.ok(paraDTO(lista));
    }

    @GetMapping("/minha")
    public ListaResponseDTO minha(@AuthenticationPrincipal Usuario usuarioAtual) {
        return paraDTO(listaService.buscarMinhaLista(usuarioAtual));
    }

    private ListaResponseDTO paraDTO(Lista lista) {
        return ListaResponseDTO.from(lista, listaService.listarMembros(lista.getId()));
    }
}

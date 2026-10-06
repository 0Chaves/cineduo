package com.nossa_lista.controller;

import com.nossa_lista.domain.Midia;
import com.nossa_lista.domain.MidiaLista;
import com.nossa_lista.domain.Usuario;
import com.nossa_lista.dto.*;
import com.nossa_lista.enums.StatusMidia;
import com.nossa_lista.service.CatalogoService;
import com.nossa_lista.service.ComentarioService;
import com.nossa_lista.service.EpisodioService;
import com.nossa_lista.service.MidiaService;
import com.nossa_lista.service.NotaService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;

/**
 * Mídia e seus sub-recursos naturais (nota, comentário) num único controller -
 * cada um teria sua própria classe quase vazia, sem ganho real de organização.
 */
@RestController
@RequestMapping("/midias")
@RequiredArgsConstructor
public class MidiaController {

    private final MidiaService midiaService;
    private final CatalogoService catalogoService;
    private final NotaService notaService;
    private final ComentarioService comentarioService;
    private final EpisodioService episodioService;

    @GetMapping("/buscar-externo")
    public List<ResultadoBuscaCatalogoDTO> buscarExterno(@RequestParam String titulo) {
        return catalogoService.buscar(titulo);
    }

    @PostMapping("/externo")
    public ResponseEntity<MidiaResponseDTO> adicionarExterno(@Valid @RequestBody MidiaEscolhaRequestDTO dto,
                                                               @AuthenticationPrincipal Usuario usuarioAtual) {
        MidiaLista item = midiaService.adicionarExterno(dto, usuarioAtual);
        return ResponseEntity.status(HttpStatus.CREATED).body(paraDTO(item));
    }

    @GetMapping
    public List<MidiaResponseDTO> listar(@RequestParam(required = false) StatusMidia status,
                                          @AuthenticationPrincipal Usuario usuarioAtual) {
        return midiaService.listarDaMinhaLista(status, usuarioAtual).stream().map(this::paraDTO).toList();
    }

    @GetMapping("/{id}")
    public MidiaResponseDTO buscar(@PathVariable Long id, @AuthenticationPrincipal Usuario usuarioAtual) {
        return paraDTO(midiaService.buscarComPermissao(id, usuarioAtual));
    }

    @PatchMapping("/{id}/status")
    public MidiaResponseDTO atualizarStatus(@PathVariable Long id, @Valid @RequestBody MidiaStatusUpdateDTO dto,
                                             @AuthenticationPrincipal Usuario usuarioAtual) {
        return paraDTO(midiaService.atualizarStatus(id, dto.status(), dto.dataAssistido(), usuarioAtual));
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> remover(@PathVariable Long id, @AuthenticationPrincipal Usuario usuarioAtual) {
        midiaService.remover(id, usuarioAtual);
        return ResponseEntity.noContent().build();
    }

    @PutMapping("/{id}/notas")
    public NotaResponseDTO avaliar(@PathVariable Long id, @Valid @RequestBody NotaRequestDTO dto,
                                    @AuthenticationPrincipal Usuario usuarioAtual) {
        return NotaResponseDTO.from(notaService.avaliar(id, dto.nota(), usuarioAtual));
    }

    @GetMapping("/{id}/comentarios")
    public List<ComentarioResponseDTO> listarComentarios(@PathVariable Long id, @AuthenticationPrincipal Usuario usuarioAtual) {
        return comentarioService.listar(id, usuarioAtual).stream().map(ComentarioResponseDTO::from).toList();
    }

    @PostMapping("/{id}/comentarios")
    public ResponseEntity<ComentarioResponseDTO> adicionarComentario(@PathVariable Long id,
                                                                       @Valid @RequestBody ComentarioRequestDTO dto,
                                                                       @AuthenticationPrincipal Usuario usuarioAtual) {
        var comentario = comentarioService.adicionar(id, dto.texto(), usuarioAtual);
        return ResponseEntity.status(HttpStatus.CREATED).body(ComentarioResponseDTO.from(comentario));
    }

    @DeleteMapping("/{id}/comentarios/{comentarioId}")
    public ResponseEntity<Void> removerComentario(@PathVariable Long id, @PathVariable Long comentarioId,
                                                    @AuthenticationPrincipal Usuario usuarioAtual) {
        comentarioService.remover(id, comentarioId, usuarioAtual);
        return ResponseEntity.noContent().build();
    }

    @GetMapping("/{id}/temporadas")
    public List<TemporadaResponseDTO> listarTemporadas(@PathVariable Long id, @AuthenticationPrincipal Usuario usuarioAtual) {
        var resultado = episodioService.listar(id, usuarioAtual);
        return resultado.temporadas().stream().map(t -> TemporadaResponseDTO.from(t, resultado.assistidos())).toList();
    }

    @PatchMapping("/{id}/episodios/{episodioId}")
    public EpisodioMarcarResponseDTO marcarEpisodio(@PathVariable Long id, @PathVariable Long episodioId,
                                                      @Valid @RequestBody EpisodioMarcarRequestDTO dto,
                                                      @AuthenticationPrincipal Usuario usuarioAtual) {
        var resultado = episodioService.marcar(id, episodioId, dto.assistido(), usuarioAtual);
        Map<Long, LocalDateTime> assistidos = resultado.dataAssistido() != null
                ? Map.of(resultado.episodio().getId(), resultado.dataAssistido())
                : Map.of();
        return new EpisodioMarcarResponseDTO(EpisodioResponseDTO.from(resultado.episodio(), assistidos), paraDTO(resultado.item()));
    }

    @PostMapping("/{id}/episodios/marcar-todos")
    public EpisodioMarcarTodosResponseDTO marcarTodosEpisodios(@PathVariable Long id,
                                                                 @RequestParam(defaultValue = "true") boolean incluirEspeciais,
                                                                 @AuthenticationPrincipal Usuario usuarioAtual) {
        MidiaLista item = episodioService.marcarTodos(id, incluirEspeciais, usuarioAtual);
        var resultado = episodioService.listar(id, usuarioAtual);
        var temporadas = resultado.temporadas().stream().map(t -> TemporadaResponseDTO.from(t, resultado.assistidos())).toList();
        return new EpisodioMarcarTodosResponseDTO(paraDTO(item), temporadas);
    }

    @PatchMapping("/{id}/temporadas/{temporadaId}")
    public EpisodioMarcarTodosResponseDTO marcarTemporada(@PathVariable Long id, @PathVariable Long temporadaId,
                                                             @Valid @RequestBody EpisodioMarcarRequestDTO dto,
                                                             @AuthenticationPrincipal Usuario usuarioAtual) {
        MidiaLista item = episodioService.marcarTemporada(id, temporadaId, dto.assistido(), usuarioAtual);
        var resultado = episodioService.listar(id, usuarioAtual);
        var temporadas = resultado.temporadas().stream().map(t -> TemporadaResponseDTO.from(t, resultado.assistidos())).toList();
        return new EpisodioMarcarTodosResponseDTO(paraDTO(item), temporadas);
    }

    private MidiaResponseDTO paraDTO(MidiaLista item) {
        Midia midia = item.getMidia();
        int minutosEpisodios = midia.suportaEpisodios() ? episodioService.somarMinutosAssistidos(midia.getId(), item.getLista().getId()) : 0;
        return MidiaResponseDTO.from(item, midiaService.listarNotas(midia.getId(), item.getLista().getId()), minutosEpisodios);
    }
}

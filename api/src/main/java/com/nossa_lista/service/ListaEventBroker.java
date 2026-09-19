package com.nossa_lista.service;

import org.springframework.stereotype.Component;
import org.springframework.web.servlet.mvc.method.annotation.SseEmitter;

import java.io.IOException;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.CopyOnWriteArrayList;

/**
 * Mantém as conexões SSE abertas por lista e distribui eventos de mudança
 * para os membros conectados, permitindo que o app atualize em tempo real
 * sem precisar reabrir para ver o que o outro membro da lista fez.
 */
@Component
public class ListaEventBroker {

    private final Map<Long, List<SseEmitter>> emittersPorLista = new ConcurrentHashMap<>();

    public SseEmitter conectar(Long listaId) {
        SseEmitter emitter = new SseEmitter(0L); // 0 = sem timeout, a conexão fica aberta até o cliente encerrar
        List<SseEmitter> emitters = emittersPorLista.computeIfAbsent(listaId, id -> new CopyOnWriteArrayList<>());
        emitters.add(emitter);

        Runnable remover = () -> emitters.remove(emitter);
        emitter.onCompletion(remover);
        emitter.onTimeout(remover);
        emitter.onError(ex -> remover.run());

        return emitter;
    }

    public void midiaAtualizada(Long listaId) {
        enviar(listaId, "midia-atualizada", Map.of());
    }

    public void comentarioAtualizado(Long listaId, Long midiaId) {
        enviar(listaId, "comentario-atualizado", Map.of("midiaId", midiaId));
    }

    public void episodiosAtualizados(Long listaId, Long midiaId) {
        enviar(listaId, "episodios-atualizados", Map.of("midiaId", midiaId));
    }

    public void atividadeCriada(Long listaId) {
        enviar(listaId, "atividade-criada", Map.of());
    }

    private void enviar(Long listaId, String evento, Object dados) {
        List<SseEmitter> emitters = emittersPorLista.get(listaId);
        if (emitters == null || emitters.isEmpty()) return;

        for (SseEmitter emitter : emitters) {
            try {
                emitter.send(SseEmitter.event().name(evento).data(dados));
            } catch (IOException | IllegalStateException ex) {
                emitter.completeWithError(ex);
                emitters.remove(emitter);
            }
        }
    }
}

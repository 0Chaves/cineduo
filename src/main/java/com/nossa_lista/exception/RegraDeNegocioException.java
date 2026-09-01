package com.nossa_lista.exception;

/**
 * Exceção genérica para violações de regras de negócio (ex: lista já tem 2 membros,
 * usuário já participa de uma lista). Reaproveitada por vários serviços em vez de
 * uma classe de exceção dedicada para cada regra.
 */
public class RegraDeNegocioException extends RuntimeException {
    public RegraDeNegocioException(String message) {
        super(message);
    }
}

package com.nossa_lista.exception;

public class TokenInvalidoException extends RuntimeException {
    public TokenInvalidoException(String message, Throwable cause) {
        super(message, cause);
    }
}

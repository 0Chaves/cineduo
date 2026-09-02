package com.nossa_lista.exception;

public class EmailJaCadastradoException extends RuntimeException {
    public EmailJaCadastradoException(String email) {
        super("Este email já está cadastrado: " + email);
    }
}
